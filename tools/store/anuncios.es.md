# Anuncio de Google Ads (campaña de aplicaciones) · español

Textos y material para la campaña de Mininoches en Google Ads (*Nueva campaña → Promoción de aplicaciones → Instalaciones de
aplicaciones → Android*). Mismas reglas que la ficha ([ficha.es.md](ficha.es.md)): lenguaje de cliente, **sin cantidad de
cuentos y sin edades**. El anuncio habla a mamá y papá, no a los niños.

Google combina los textos solo; conviene llenar todos los huecos.

## Títulos — hasta 5, máximo 30 caracteres cada uno

| # | Título | Caracteres |
| --- | --- | --- |
| 1 | Cuentos para dormir | 19 |
| 2 | Prueba 7 días gratis | 20 |
| 3 | Escúchalo con la luz apagada | 28 |
| 4 | Cuentos con voz y dibujos | 25 |
| 5 | Piratas, castillos y cohetes | 28 |

Otros, por si quieres cambiar alguno: «Mininoches: cuentos de noche» (28) · «Cuentos con una enseñanza» (25) ·
«La hora del cuento, más fácil» (29) · «Sin anuncios y sin registro» (27).

## Descripciones — hasta 5, máximo 90 caracteres cada una

| # | Descripción | Caracteres |
| --- | --- | --- |
| 1 | Cuentos para dormir narrados con voz cálida, con dibujos animados y una enseñanza. | 82 |
| 2 | «Solo escuchar» con la pantalla oscura y un temporizador que baja el volumen poco a poco. | 89 |
| 3 | Piratas buenos, castillos y cohetes a la luna: tres mundos para soñar cada noche. | 81 |
| 4 | Pruébalo 7 días gratis y cancela cuando quieras desde Google Play. | 66 |
| 5 | Honestidad, valentía, amistad: cada cuento termina con una enseñanza sencilla. | 78 |

## Video

`art/store/video/` (se rehace con `python3 tools/store/video_anuncio.py <carpeta_de_grabaciones>`; ver el script):

| Archivo | Formato | Dónde se ve |
| --- | --- | --- |
| `mininoches-anuncio-vertical.mp4` | 1080×1920 (9:16) | YouTube Shorts, otras apps a pantalla completa |
| `mininoches-anuncio-horizontal.mp4` | 1920×1080 (16:9) | YouTube |
| `mininoches-anuncio-cuadrado.mp4` | 1080×1080 (1:1) | Discover, Gmail, otras apps |

27 segundos: inicio de la app → «Galletas para todos» → «Las sombras del cuarto» → «¿Dónde está Chispa?» → tarjeta final
«Prueba 7 días gratis». Son escenas reales de la app con la voz de Isabela y la música suave de fondo.

Google Ads solo acepta videos **subidos a YouTube**: súbelos al canal de la cuenta (pueden quedar como «No listado») y pega
los enlaces en la campaña.

## Imágenes

Si no se ponen, Google toma las capturas y el gráfico de la ficha de Play. Ya existen en `art/store/play/`.

## Presupuesto y medición

- Empezar con 5–10 USD al día durante 2–3 semanas, objetivo **instalaciones**.
- **No se puede optimizar por suscripciones.** La app está en la Política para Familias (dirigida a niños). Google Ads ya
  no ofrece conversiones de Google Play para esas apps, y la política no deja enviar el ID de publicidad. Por eso **no**
  se añade Firebase/Analytics; además habría que cambiar el formulario de seguridad de datos («no se recopilan datos»).
- Las suscripciones se miden en Play Console (*Monetización → Suscripciones* y *Estadísticas*), comparando los días de
  la campaña con los de antes.
