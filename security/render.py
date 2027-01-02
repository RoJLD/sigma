"""The controls as a page to read and tick, made from controls.json.

    python security/render.py            # writes security/controles.md
    python security/render.py --check    # exit 1 when a file was edited by hand or the page is behind

controls.json is a copy made by a tool from the standard it comes from: do not edit it here. Standard library only.
"""

from __future__ import annotations

import hashlib
import json
import sys
from pathlib import Path

HERE = Path(__file__).resolve().parent
LIST, PAGE = HERE / "controls.json", HERE / "controles.md"


def digest(doc: dict) -> str:
    body = {k: v for k, v in doc.items() if k != "sha256"}
    return hashlib.sha256(json.dumps(body, ensure_ascii=False, sort_keys=True).encode("utf-8")).hexdigest()


def page(doc: dict) -> str:
    targets = {t["id"]: t for t in doc["targets"]}
    out = ["# Les contrôles de sécurité, à cocher", "",
           "Page produite par `render.py` depuis `controls.json` : ne la modifiez pas à la main. "
           "Comment s'en servir : [README](README.md).", "", "## Choisir son niveau", "", doc["level_rule_fr"], ""]
    out += [f"- **Niveau {x['id']}, {x['name_fr']}.** {x['meaning_fr']}" for x in doc["levels"]]
    out += ["", "## Ce que l'on contrôle", ""]
    out += [f"- **{t['name_fr']}.** {t['what_fr']}" for t in doc["targets"]]
    for level in doc["levels"]:
        out += ["", f"## Niveau {level['id']} : {level['name_fr']}"]
        for family in doc["families"]:
            mine = [c for c in doc["controls"] if (c["level"], c["family"]) == (level["id"], family["id"])]
            if not mine:
                continue
            out += ["", f"### {family['name_fr']}", "", f"_{family['question_fr']}_", ""]
            for c in mine:
                refs = f" _({', '.join(c['refs'])})_" if c["refs"] else ""
                out.append(f"- [ ] `{c['id']}` **{targets[c['target']]['name_fr']}.** {c['control_fr']}{refs}")
    out += ["", "## Les normes citées", ""]
    for s in doc["standards"]:
        read = "" if s["read"] else " (citée de mémoire, à vérifier)"
        version = f", version {s['version']}" if s["version"][0].isdigit() else ""     # a law has dates, no version
        out.append(f"- [{s['name']}]({s['url']}){version}{read}")
    return "\n".join(out) + "\n"


def main(argv: list[str]) -> int:
    doc = json.loads(LIST.read_text(encoding="utf-8"))
    if digest(doc) != doc["sha256"]:
        print("controls.json was edited by hand: its sha256 is another one", file=sys.stderr)
        return 1
    if argv == ["--check"]:
        if not PAGE.is_file() or PAGE.read_text(encoding="utf-8") != page(doc):
            print("controles.md is behind: python security/render.py", file=sys.stderr)
            return 1
        return 0
    if argv:
        print(__doc__, file=sys.stderr)
        return 2
    PAGE.write_text(page(doc), encoding="utf-8", newline="\n")
    return 0


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
