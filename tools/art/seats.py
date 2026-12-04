#!/usr/bin/env python3
"""Asientos: lo que va debajo de un personaje que se sienta (`sit`, `sit_sad`), para que no se siente en el aire.

La app pone el asiento de cada lugar (`places.<id>.seat` en `art/<pack>/index.json`) detrás de quien está sentado, a su
misma escala: la tabla queda a la altura de la cadera de la pose sentada y asoma a los dos lados del cuerpo. En la aldea es
un banco; en la colina, un tronco; en el barco, un cajón; en la playa, una roca; en la nave, un taburete.

Convención de los objetos (props.py): origen en la base, y hacia abajo. La parte de arriba del asiento está en y≈-46,
la cadera de la pose sentada (root -75 + 33 de bajada en `sit`).

    python3 tools/art/seats.py     # escribe los asientos y los añade al índice de cada pack (sin regenerar lo demás)

Los generadores de cada pack (medieval_kit.py, mar_kit.py, cosmos_kit.py y sus *_scenes.py) también los incluyen.
"""
import json
from pathlib import Path

from medieval_kit import S, ell, node, rrect, shine

ROOT = Path(__file__).resolve().parents[2]
ART = ROOT / "art"  # fuente de verdad; tools/sync_assets.sh lo copia a la app
OUTLINE = "#3a2412"


def _rig(id_, name, viewbox, shapes):
    return {"format": "caldero-rig", "version": 1, "id": id_, "name": name, "rig": "prop", "viewBox": viewbox,
            "bodyScale": 1.0, "rest": {}, "itemUpright": False, "itemTilt": 0, "palette": {},
            "root": node("root", (0, 0), shapes=shapes)}


def banco():
    """Banco de madera de la plaza: una tabla larga sobre dos patas."""
    legs = [S(rrect(x, -42, 11, 42, 2), "#7a4a1b", OUTLINE, 2.5) for x in (-64, 53)]
    brace = [S(rrect(-58, -22, 116, 6, 2), "#6a3e16", OUTLINE, 2)]
    top = [S(rrect(-76, -50, 152, 12, 4), "#a8703c", "#4a2c14", 2.5), S(rrect(-74, -40, 148, 3, 1), "#000000", None, 0, 0.18),
           S("M-66,-46 L-30,-46 M10,-45 L44,-45", None, "#c88a50", 2)]
    return _rig("asiento_banco", "Banco", [-82, -58, 164, 62], legs + brace + top)


def tronco():
    """Tronco caído, tumbado de lado, para sentarse en el campo."""
    bark = [S(rrect(-78, -50, 150, 48, 22), "#8a5a2b", OUTLINE, 2.5),
            S("M-60,-38 C-40,-34 -20,-40 0,-36 M-50,-18 C-28,-14 -6,-20 20,-16 M10,-42 C26,-38 40,-42 54,-38", None, "#5e3a18", 2.5),
            S(rrect(-74, -48, 140, 8, 4), "#ffffff", None, 0, 0.12)]
    end = [S(ell(66, -26, 13, 24), "#e0b67a", OUTLINE, 2.5), S(ell(66, -26, 8, 15), None, "#a87a44", 2),
           S(ell(66, -26, 3, 6), None, "#a87a44", 2)]
    return _rig("asiento_tronco", "Tronco", [-84, -56, 168, 60], bark + end)


def cajon():
    """Cajón de madera del puerto o del barco."""
    box = [S(rrect(-62, -52, 124, 52, 4), "#b07a44", OUTLINE, 2.5),
           S("M-62,-35 L62,-35 M-62,-18 L62,-18", None, "#7a4a1b", 2.5),
           S("M-56,-48 L56,-4 M56,-48 L-56,-4", None, "#8a5a2b", 3, 0.6),
           S(rrect(-60, -50, 120, 6, 3), "#ffffff", None, 0, 0.15)]
    nails = [S(ell(x, y, 2, 2), "#4a3a30", None, 0) for x in (-54, 54) for y in (-44, -10)]
    return _rig("asiento_cajon", "Cajón", [-68, -58, 136, 62], box + nails)


def _rock(id_, name, fill, light, craters):
    body = [S("M-80,0 C-84,-22 -64,-46 -24,-49 C14,-52 62,-46 78,-22 C84,-10 82,0 80,0 Z", fill, "#3a3f4a", 2.5),
            shine("M-56,-34 C-40,-44 -10,-46 14,-44 C-6,-40 -30,-36 -50,-26 Z"),
            S("M-20,-14 C0,-20 24,-18 40,-10", None, light, 2.5, 0.6)]
    body += [S(ell(x, y, r, r * 0.55), None, "#5a5478", 2, 0.7) for x, y, r in craters]
    return _rig(id_, name, [-86, -58, 172, 62], body)


def roca():
    """Roca lisa de la playa o la laguna."""
    return _rock("asiento_roca", "Roca", "#9aa0a8", "#c8ccd2", [])


def roca_luna():
    """Roca de luna, con cráteres, para los planetas y la luna."""
    return _rock("asiento_roca_luna", "Roca de luna", "#a59cc8", "#d4ccf0", [(-36, -30, 9), (24, -20, 7), (50, -34, 5)])


def taburete():
    """Taburete redondo de la nave y del observatorio, con borde que brilla."""
    shapes = [S(ell(0, -4, 36, 6), "#3a4a7a", "#1a2240", 2), S(rrect(-6, -42, 12, 38, 4), "#8a96b8", "#2a3250", 2),
              S(rrect(-64, -52, 128, 14, 7), "#5a7ac8", "#1a2a5a", 2.5), S(rrect(-60, -50, 120, 4, 2), "#bfe0ff", None, 0, 0.6)]
    return _rig("asiento_taburete", "Taburete", [-70, -58, 140, 62], shapes)


BUILDERS = {"medieval": [banco, tronco], "mar": [cajon, roca], "cosmos": [taburete, roca_luna]}

# Asiento de cada lugar (el resto de lugares de cada pack usan el primero de la lista).
SEATS = {
    "medieval": {"bosque": "asiento_tronco", "colina": "asiento_tronco", "rio": "asiento_tronco", "vado": "asiento_tronco",
                 "lago": "asiento_tronco", "cueva": "asiento_tronco"},
    "mar": {"playa": "asiento_roca", "laguna": "asiento_roca", "selva": "asiento_roca", "arrecife": "asiento_roca",
            "cueva_tesoro": "asiento_roca"},
    "cosmos": {"luna": "asiento_roca_luna", "planeta_cristal": "asiento_roca_luna", "planeta_jardin": "asiento_roca_luna",
               "anillos": "asiento_roca_luna", "espacio": "asiento_roca_luna"},
}
DEFAULT = {"medieval": "asiento_banco", "mar": "asiento_cajon", "cosmos": "asiento_taburete"}


def build(pack):
    return [b() for b in BUILDERS[pack]]


def seat_for(pack, place):
    return SEATS[pack].get(place, DEFAULT[pack])


def add_seats(pack, places):
    """Pone `seat` en cada lugar del bloque `places` de un índice (lo usan los *_scenes.py al escribirlo)."""
    for pid, info in places.items():
        info["seat"] = seat_for(pack, pid)
    return places


def main():
    for pack in BUILDERS:
        out = ART / pack
        index_path = out / "index.json"
        index = json.loads(index_path.read_text(encoding="utf-8"))
        for r in build(pack):
            (out / "rigs" / f"{r['id']}.json").write_text(json.dumps(r, ensure_ascii=False, separators=(",", ":")), encoding="utf-8")
            path = f"{pack}/rigs/{r['id']}.json"
            if path not in index["rigs"]:
                index["rigs"].append(path)
        add_seats(pack, index["places"])
        index_path.write_text(json.dumps(index, ensure_ascii=False, indent=1), encoding="utf-8")
        print(f"{pack}: {', '.join(r['id'] for r in build(pack))}")


if __name__ == "__main__":
    main()
