#!/usr/bin/env python3
"""Revisa que lo que se MUEVE en el dibujo no contradiga lo que dice el texto de la escena.

El revisor visual (tools/audit/visual_audit.py) mira imágenes fijas y no ve las animaciones del fondo: las aspas del
molino que giran, la luz del faro que barre el mar. Si el texto dice «no había ni una pizca de viento, así que el
molino no giraba», las aspas no pueden seguir girando; si dice «la lámpara se apagó», la luz del faro no puede seguir
encendida. Cada escena lo pide con `still` (partes del fondo quietas) y `hide` (partes que no se ven).

Uso:
    python3 tools/content/check_motion.py                # todos los packs; sale con 1 si hay contradicciones
    python3 tools/content/check_motion.py --todo         # también las escenas que conviene mirar a mano

Para añadir una parte animada nueva (una bandera, una vela), se añade a REGLAS con las frases que la contradicen.
"""
from __future__ import annotations

import argparse
import json
import re
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
ART = ROOT / "app/assets/art"

VIENTO_NO = (
    r"sin viento|no (?:hay|había|habia|hubo|soplaba|sopla)(?: ni una pizca de| nada de| ni un poco de| ni gota de)? "
    r"(?:viento|brisa)|ni (?:una )?(?:pizca de |gota de )?(?:viento|brisa)|calma chicha|"
    r"(?:molino|aspas)[^.]{0,40}\bno (?:gira|giran|giraba|giraban|se mov|se mueve|daba vueltas|da vueltas)|"
    r"(?:molino|aspas)[^.]{0,20}quiet"
)
VIENTO_SI = r"(?:molino|aspas)(?:(?!\bno\b)[^.]){0,40}\b(?:empez|se pusieron a girar|giraron|gira(?:ba|ban)?\b|dar vueltas|vuelta tras)"

# parte del fondo (prefijo del nodo animado), lugares donde existe, directiva que la arregla y frases.
REGLAS = [
    {
        "parte": "wheel", "lugares": {"aldea", "castillo"}, "clave": "still",
        "que": "las aspas del molino giran",
        "contradice": VIENTO_NO, "pide_movimiento": VIENTO_SI,
    },
    {
        "parte": "beam", "lugares": {"faro"}, "clave": "hide",
        "que": "la luz del faro está encendida",
        "contradice": r"(?:lámpara|luz|faro)[^.]{0,30}(?:apagad|se apagó)|se apagó[^.]{0,30}(?:lámpara|luz|faro)|"
                      r"(?:lámpara|luz)[^.]{0,20}parpade[^.]{0,30}se apagó|mar quedó oscuro|faro (?:sin luz|a oscuras)",
        "pide_movimiento": r"luz del faro (?:empezó a girar|giraba|gira)|la luz se encendió|encendió la (?:lámpara|mecha)",
    },
]


def scene_parts(pack: str, place: str, time: str | None, season: str | None) -> set[str]:
    """Ids de las partes animadas del fondo que se ve en ese lugar, hora y estación (como sceneFor de la app)."""
    index = json.loads((ART / pack / "index.json").read_text(encoding="utf-8"))
    info = index.get("places", {}).get(place)
    if not info:
        return set()
    looks = info.get("looks", {})
    sid = info["scene"]
    if time:
        sid = looks.get(f"{time}__{season}" if season else time) or looks.get(time) or info["scene"]
    path = ART / pack / "scenes" / f"{sid}.json"
    if not path.exists():
        return set()
    scene = json.loads(path.read_text(encoding="utf-8"))
    ids: set[str] = set()

    def walk(node):
        if node.get("anim"):
            ids.add(node["id"])
        for k in ("pre", "post"):
            for c in node.get(k) or []:
                walk(c)

    for layer in scene["layers"]:
        walk(layer)
    return ids


def check(packs: list[Path], todo: bool) -> int:
    errors = 0
    for pack_path in packs:
        pack = json.loads(pack_path.read_text(encoding="utf-8"))
        name = pack_path.parent.name
        if not (ART / name / "index.json").exists():
            continue
        for prem in pack.get("premises", []):
            cast = prem.get("cast", {})
            for beat in prem.get("beats", []):
                for v in beat.get("variants", []):
                    sc = v.get("scene") or {}
                    slot = cast.get(sc.get("bg"), {})
                    places = slot.get("ids") or []
                    text = v.get("text", "")
                    for regla in REGLAS:
                        for place in places:
                            if place not in regla["lugares"]:
                                continue
                            parts = scene_parts(name, place, sc.get("time"), sc.get("season"))
                            if not any(p == regla["parte"] or p.startswith(regla["parte"]) for p in parts):
                                continue
                            pedido = regla["parte"] in (sc.get(regla["clave"]) or [])
                            dice_no = re.search(regla["contradice"], text, re.I)
                            dice_si = re.search(regla["pide_movimiento"], text, re.I)
                            where = f"{name}/{prem['id']}/{v['id']}"
                            if dice_no and not dice_si and not pedido:
                                errors += 1
                                print(f"✗ {where}: el texto dice «{dice_no.group(0)}», pero {regla['que']}. "
                                      f"Añade \"{regla['clave']}\": [\"{regla['parte']}\"] a la escena.")
                            elif dice_si and pedido:
                                errors += 1
                                print(f"✗ {where}: el texto dice «{dice_si.group(0)}», pero la escena pide "
                                      f"{regla['clave']}: {regla['parte']}. Quítalo.")
                            elif todo and pedido and not dice_no:
                                print(f"· {where}: {regla['clave']} {regla['parte']} sin que esta escena lo diga "
                                      f"(bien si sigue la historia de la escena anterior).")
    print(f"{errors} contradicciones entre el texto y lo que se mueve")
    return errors


def main() -> None:
    ap = argparse.ArgumentParser(description=__doc__.splitlines()[0])
    ap.add_argument("packs", nargs="*", type=Path)
    ap.add_argument("--todo", action="store_true", help="lista también los still/hide heredados de otra escena")
    a = ap.parse_args()
    packs = a.packs or sorted((ROOT / "content/packs").glob("*/pack.json"))
    sys.exit(1 if check(packs, a.todo) else 0)


if __name__ == "__main__":
    main()
