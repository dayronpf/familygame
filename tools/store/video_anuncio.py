#!/usr/bin/env python3
"""Video corto para el anuncio de Google Ads (y YouTube): escenas reales de la app con la voz de Isabela.

Usa grabaciones de pantalla del emulador (`adb shell screenrecord`, 1080×2400) de la app reproduciendo cuentos gratis en
«Ver y escuchar». El audio NO sale de la grabación (screenrecord no graba sonido): se pone el audio de la escena desde
`app/assets/voz/es/audio`, empezando en el corte de escena del video, así el resaltado del texto va con la voz.

    python3 tools/store/video_anuncio.py <carpeta_con_grabaciones> [salida]   # requiere Pillow y ffmpeg

Grabaciones que espera (nombre → qué contiene):
    rec_home.mp4      pantalla de inicio
    rec_galletas.mp4  «Galletas para todos», escenas 2 y 3 (corte a la escena 3 en ~17,5 s)
    rec_sombras.mp4   «Las sombras del cuarto», corte a la escena 6 en ~1,8 s
    rec_chispa.mp4    «¿Dónde está Chispa?», corte a la escena 2 en ~2,2 s

Salen tres formatos (vertical 9:16, horizontal 16:9 y cuadrado 1:1) en `art/store/video/`.
Reglas de los textos: lenguaje de cliente, sin cantidad de cuentos y sin edades.
"""
import subprocess
import sys
import tempfile
from pathlib import Path

from PIL import Image, ImageDraw, ImageFont

ROOT = Path(__file__).resolve().parents[2]
VOZ = ROOT / "app/assets/voz/es/audio"
MUSICA = ROOT / "app/assets/audio/ambient.ogg"
JINGLE = ROOT / "app/assets/audio/splash.m4a"
ICONO = ROOT / "art/app_icon/icon-1024.png"
FUENTE = "/System/Library/Fonts/Supplemental/Arial Rounded Bold.ttf"

FONDO = (21, 16, 52)
AMARILLO = (255, 200, 77)
CREMA = (246, 236, 214)
FPS = 30

# Recorte de la pantalla del teléfono: del dibujo hasta el final del texto (sin barra de estado ni controles).
RECORTE = (0, 235, 1080, 1290)  # x, y, ancho, alto
RECORTE_Y = {"rec_home": 290}  # la pantalla de inicio empieza más abajo (sin los botones de arriba)

# (grabación, segundo de inicio, duración, audio de la escena o None, desde qué segundo del audio, letrero)
TOMAS = [
    ("rec_home", 0.2, 2.5, None, 0, "Cuentos para dormir"),
    ("rec_galletas", 17.5, 6.9, "6099ee51f92d1ff0", 0, "Narrados con voz cálida"),
    ("rec_sombras", 1.8, 5.7, "87f49512c9fb3258", 0, "Con dibujos animados"),
    ("rec_chispa", 2.2, 7.5, "b6f3feaff90eecde", 0, "Tres mundos para soñar"),
]
FINAL = 4.5

FORMATOS = {
    # nombre: (ancho, alto, caja del teléfono (x, y, alto), letrero (x centro, y centro, tamaño), ancho del letrero)
    "vertical": (1080, 1920, (0, 400, 1290), (540, 215, 84), 980),
    "horizontal": (1920, 1080, (150, 50, 980), (1440, 470, 92), 760),
    "cuadrado": (1080, 1080, (0, 215, 820), (540, 115, 72), 1000),
}


def fuente(px):
    return ImageFont.truetype(FUENTE, px)


def texto_centrado(d, cx, cy, texto, px, color, ancho_max):
    """Escribe el texto centrado en (cx, cy), partido en líneas que quepan en ancho_max."""
    f = fuente(px)
    palabras, lineas, linea = texto.split(), [], ""
    for p in palabras:
        prueba = (linea + " " + p).strip()
        if d.textlength(prueba, font=f) <= ancho_max:
            linea = prueba
        else:
            lineas.append(linea)
            linea = p
    lineas.append(linea)
    alto = px * 1.18
    y = cy - alto * len(lineas) / 2
    for l in lineas:
        d.text((cx, y + alto / 2), l, font=f, fill=color, anchor="mm")
        y += alto


def capa_letrero(fmt, texto, out):
    """PNG transparente con el letrero de la toma y la marca abajo (en vertical)."""
    w, h, _, (cx, cy, px), ancho = FORMATOS[fmt]
    im = Image.new("RGBA", (w, h), (0, 0, 0, 0))
    d = ImageDraw.Draw(im)
    texto_centrado(d, cx, cy, texto, px, AMARILLO, ancho)
    if fmt == "horizontal":
        marca(im, 1440, 760, 110)
    elif fmt == "vertical":
        marca(im, 540, 1800, 96)
    im.save(out)


def marca(im, cx, cy, lado):
    """Icono redondeado y el nombre de la app, centrados en (cx, cy)."""
    d = ImageDraw.Draw(im)
    icono = Image.open(ICONO).convert("RGBA").resize((lado, lado), Image.LANCZOS)
    mascara = Image.new("L", (lado, lado), 0)
    ImageDraw.Draw(mascara).rounded_rectangle((0, 0, lado, lado), radius=lado // 4.5, fill=255)
    f = fuente(int(lado * 0.5))
    nombre = "Mininoches"
    tw = d.textlength(nombre, font=f)
    x0 = int(cx - (lado + 24 + tw) / 2)
    im.paste(icono, (x0, int(cy - lado / 2)), mascara)
    d.text((x0 + lado + 24, cy), nombre, font=f, fill=CREMA, anchor="lm")


def tarjeta_final(fmt, out):
    w, h = FORMATOS[fmt][:2]
    im = Image.new("RGB", (w, h), FONDO)
    d = ImageDraw.Draw(im)
    lado = {"vertical": 420, "horizontal": 330, "cuadrado": 300}[fmt]
    cy = {"vertical": 640, "horizontal": 300, "cuadrado": 290}[fmt]
    icono = Image.open(ICONO).convert("RGBA").resize((lado, lado), Image.LANCZOS)
    mascara = Image.new("L", (lado, lado), 0)
    ImageDraw.Draw(mascara).rounded_rectangle((0, 0, lado, lado), radius=lado // 4.5, fill=255)
    im.paste(icono, ((w - lado) // 2, cy - lado // 2), mascara)
    escala = {"vertical": 1.0, "horizontal": 0.9, "cuadrado": 0.78}[fmt]
    y = cy + lado // 2 + int(110 * escala)
    for texto, px, color in [("Mininoches", 120, CREMA), ("Cuentos para dormir", 70, CREMA)]:
        d.text((w / 2, y), texto, font=fuente(int(px * escala)), fill=color, anchor="mm")
        y += int(px * escala * 1.35)
    # botón amarillo
    f = fuente(int(68 * escala))
    texto = "Prueba 7 días gratis"
    tw = d.textlength(texto, font=f)
    bh, pad = int(130 * escala), int(60 * escala)
    y += int(40 * escala)
    d.rounded_rectangle(((w - tw) / 2 - pad, y, (w + tw) / 2 + pad, y + bh), radius=bh // 2, fill=AMARILLO)
    d.text((w / 2, y + bh / 2), texto, font=f, fill=FONDO, anchor="mm")
    y += bh + int(70 * escala)
    d.text((w / 2, y), "En Google Play", font=fuente(int(50 * escala)), fill=(200, 190, 230), anchor="mm")
    im.save(out)


def ff(*args):
    subprocess.run(["ffmpeg", "-v", "error", "-y", *map(str, args)], check=True)


def toma(fmt, rec, ini, dur, audio, a_ini, letrero_png, out):
    w, h, (px, py, ph), _, _ = FORMATOS[fmt]
    cx, cy, cw, ch = RECORTE
    cy = RECORTE_Y.get(Path(rec).name, cy)
    pw = round(cw * ph / ch) // 2 * 2
    if fmt != "horizontal":
        px = (w - pw) // 2
    mascara = Path(letrero_png).with_suffix(".mask.png")
    m = Image.new("L", (pw, ph), 0)
    ImageDraw.Draw(m).rounded_rectangle((0, 0, pw - 1, ph - 1), radius=36, fill=255)
    m.save(mascara)
    filtro = (
        f"color=c=0x{FONDO[0]:02x}{FONDO[1]:02x}{FONDO[2]:02x}:s={w}x{h}:r={FPS}:d={dur}[bg];"
        f"[0:v]trim=start={ini}:duration={dur},setpts=PTS-STARTPTS,fps={FPS},crop={cw}:{ch}:{cx}:{cy},scale={pw}:{ph},"
        f"format=rgba[cr];[cr][2:v]alphamerge[ph];"
        f"[bg][ph]overlay={px}:{py}:shortest=1[v1];[v1][1:v]overlay=0:0,"
        f"fade=t=in:st=0:d=0.25,fade=t=out:st={dur - 0.25}:d=0.25,format=yuv420p[v]"
    )
    entradas = ["-i", f"{rec}.mp4", "-loop", "1", "-t", dur, "-i", letrero_png, "-loop", "1", "-t", dur, "-i", mascara]
    if audio:
        entradas += ["-ss", a_ini, "-t", dur, "-i", VOZ / f"{audio}.m4a"]
        filtro += f";[3:a]aresample=48000,apad,atrim=0:{dur},afade=t=out:st={dur - 0.3}:d=0.3,aformat=channel_layouts=stereo[a]"
    else:
        filtro += f";anullsrc=r=48000:cl=stereo,atrim=0:{dur}[a]"
    ff(*entradas, "-filter_complex", filtro, "-map", "[v]", "-map", "[a]",
       "-c:v", "libx264", "-preset", "slow", "-crf", "18", "-c:a", "aac", "-b:a", "192k", out)


def final(fmt, png, out):
    ff("-loop", "1", "-t", FINAL, "-i", png, "-i", JINGLE, "-filter_complex",
       f"[0:v]fps={FPS},fade=t=in:st=0:d=0.35,format=yuv420p[v];"
       f"[1:a]aresample=48000,aformat=channel_layouts=stereo,volume=0.8,apad,atrim=0:{FINAL},afade=t=out:st={FINAL - 0.6}:d=0.6[a]",
       "-map", "[v]", "-map", "[a]", "-c:v", "libx264", "-preset", "slow", "-crf", "18", "-c:a", "aac", "-b:a", "192k", out)


def main():
    rec_dir = Path(sys.argv[1]).resolve()
    salida = Path(sys.argv[2]) if len(sys.argv) > 2 else ROOT / "art/store/video"
    salida.mkdir(parents=True, exist_ok=True)
    total = sum(t[2] for t in TOMAS) + FINAL
    with tempfile.TemporaryDirectory() as tmp:
        tmp = Path(tmp)
        for fmt in FORMATOS:
            partes = []
            for i, (rec, ini, dur, audio, a_ini, texto) in enumerate(TOMAS):
                png = tmp / f"{fmt}_{i}.png"
                capa_letrero(fmt, texto, png)
                parte = tmp / f"{fmt}_{i}.mp4"
                toma(fmt, rec_dir / rec, ini, dur, audio, a_ini, png, parte)
                partes.append(parte)
            png = tmp / f"{fmt}_final.png"
            tarjeta_final(fmt, png)
            parte = tmp / f"{fmt}_final.mp4"
            final(fmt, png, parte)
            partes.append(parte)
            lista = tmp / f"{fmt}.txt"
            lista.write_text("".join(f"file '{p}'\n" for p in partes))
            unido = tmp / f"{fmt}_unido.mp4"
            ff("-f", "concat", "-safe", "0", "-i", lista, "-c", "copy", unido)
            # música de fondo suave debajo de todo
            out = salida / f"mininoches-anuncio-{fmt}.mp4"
            ff("-i", unido, "-i", MUSICA, "-filter_complex",
               f"[1:a]aresample=48000,aformat=channel_layouts=stereo,volume=0.22,atrim=0:{total},"
               f"afade=t=in:st=0:d=0.8,afade=t=out:st={total - 1.2}:d=1.2[m];[0:a][m]amix=inputs=2:normalize=0[a]",
               "-map", "0:v", "-map", "[a]", "-c:v", "copy", "-c:a", "aac", "-b:a", "192k", "-movflags", "+faststart", out)
            Image.open(tmp / f"{fmt}_final.png").save(salida / f"tarjeta-final-{fmt}.png")
            print(f"{fmt}: {out.relative_to(ROOT)} ({total:.1f} s)")


if __name__ == "__main__":
    main()
