"""Sigma's public catalogue, produced.

    python produce.py [--brain BRAIN] [--parts parts.json] [--out ../catalogue.json]
                      [--engine-catalogue FILE] [--registry modules.yaml] [--at ISO] [--check]

One ``catalogue/v1`` document that the Manager, the page and the questionnaire read. It joins three sources:

- **the engine's own catalogue, emitted in a neutral brain** (``brain init`` in an empty folder, then ``brain
  catalogue emit``): the modules under their neutral names, the distributions and the three base presets. A private
  brain's emit carries its registry's module ids, which are never published; ``--engine-catalogue FILE`` reads an
  emit made elsewhere instead;
- **parts.json**, the typed half: the parts and their states, their labels, the installer of each available part,
  the part's own commands, the channels and the five public presets;
- **the module registry's realisations** (``--registry``, optional, read with PyYAML where it is installed): a
  cross-check only. A part marked available must be shipped by a realisation that is built.

Added keys only (a v1 reader ignores them): a brick's ``number``, ``of``, ``state``, ``labels``, ``platforms`` and
``distribution``; a distribution's ``brick``, ``install``, ``commands``, ``guides``, ``sheets``, ``contact`` and
``later``; a preset's ``number``, ``audience``, ``parts``, ``parts_with_agents``, ``without_agents``, ``team`` and
``labels``; the document's ``channels`` and ``rules``. A number is what a setup code holds: given once, never reused,
never moved. ``brain catalogue validate``
checks the result. Standard library only. Exit 0 when written (or, with ``--check``, when the file is current), 1
when a check fails, 2 on a usage error.
"""

from __future__ import annotations

import argparse
import copy
import datetime
import json
import os
import shutil
import subprocess
import sys
import tempfile
from pathlib import Path

HERE = Path(__file__).resolve().parent
BY = "sigma-catalogue 0.1.0"
STATES = ("available", "preparation", "planned", "private")
OF = ("profile", "machine")     # a part that keeps its things per profile, or one for the whole machine
OWNER = "Ada Example"


class Refused(Exception):
    """A source that does not hold: said in one line, exit 1."""


def run(cmd: list[str], env: dict | None = None, cwd: Path | None = None) -> tuple[int, str]:
    try:
        r = subprocess.run(cmd, env=env, cwd=cwd, capture_output=True, text=True, encoding="utf-8", errors="replace",
                           timeout=300)
    except (OSError, subprocess.SubprocessError) as exc:
        return 127, f"{cmd[0]}: {exc}"
    return r.returncode, (r.stdout or "") + (r.stderr or "")


def neutral_emit(brain: str) -> dict:
    """The engine's catalogue from a brain that holds no registry of its own: a new brain in a temporary folder,
    with its own BRAIN_HOME, so nothing of the caller's brain is read or written."""
    work = Path(tempfile.mkdtemp(prefix="sigma-catalogue-"))
    try:
        env = {k: v for k, v in os.environ.items() if not k.upper().startswith(("BRAIN_", "CLAUDE_"))}
        env["BRAIN_HOME"] = str(work / "home")
        root = work / "neutral"
        code, out = run([brain, "init", str(root), "--owner", OWNER, "--apply"], env=env, cwd=work)
        if code != 0:
            raise Refused(f"brain init failed in a temporary folder (exit {code}): {out.strip()[-400:]}")
        target = work / "engine.json"
        code, out = run([brain, "--root", str(root), "catalogue", "emit", "--out", str(target)], env=env, cwd=work)
        if code != 0 or not target.is_file():
            raise Refused(f"brain catalogue emit failed (exit {code}): {out.strip()[-400:]}")
        return json.loads(target.read_text(encoding="utf-8-sig"))
    finally:
        shutil.rmtree(work, ignore_errors=True)


def need(condition: bool, message: str) -> None:
    if not condition:
        raise Refused(message)


def need_numbers(rows: list[dict], what: str) -> None:
    """The numbers a setup code names its parts and presets by: whole, from 1, each used once."""
    numbers = [r["number"] for r in rows if "number" in r]
    need(all(isinstance(n, int) and n > 0 for n in numbers), f"parts.json: a {what}'s number is a whole number from 1")
    need(len(set(numbers)) == len(numbers), f"parts.json: two {what}s share a number")


def join_bricks(parts: dict, dists: dict) -> list[dict]:
    """One brick per part, with its state; an available part names the distribution that installs it."""
    bricks = []
    need_numbers(parts["parts"], "part")
    for p in parts["parts"]:
        need(p["state"] == "private" or "number" in p, f"parts.json: part {p['id']} has no number: no setup code could "
                                                       "name it")
        need(p.get("of") in OF, f"parts.json: part {p['id']}: of is {p.get('of')!r}, none of {', '.join(OF)}")
        need(p["state"] in STATES, f"parts.json: part {p['id']}: state {p['state']!r} is none of {', '.join(STATES)}")
        brick = {"id": p["id"], "name": p["labels"]["en"]["name"], "description": p["labels"]["en"]["role"],
                 "of": p["of"], "state": p["state"], "platforms": p.get("platforms", []), "labels": p["labels"]}
        if "number" in p:
            brick["number"] = p["number"]
        dist = p.get("distribution")
        if p["state"] == "available":
            need(dist in dists, f"parts.json: part {p['id']} is available but its distribution {dist!r} is not one "
                                f"the engine's catalogue ships ({', '.join(sorted(dists)) or 'none'})")
            need(dist in parts.get("install", {}),
                 f"parts.json: part {p['id']} is available but install has no entry for {dist!r}")
            brick["distribution"] = dist
        else:
            need(not dist, f"parts.json: part {p['id']} is {p['state']} and names a distribution: only an available "
                           "part installs")
        bricks.append(brick)
    return bricks


def join_installs(parts: dict, dists: dict, bricks: list[dict]) -> None:
    """Each installer block laid on its distribution; the signed tag is the emitted version's, never typed."""
    owner_of = {b["distribution"]: b["id"] for b in bricks if "distribution" in b}
    for dist_id, block in parts.get("install", {}).items():
        need(dist_id in dists, f"parts.json: install names {dist_id!r}, which the engine's catalogue does not ship")
        d = dists[dist_id]
        need(bool(d.get("version")),
             f"the engine's catalogue gives distribution {dist_id!r} no version: nothing to install")
        install = copy.deepcopy(block)
        install["ref"] = "v" + d["version"]
        d["brick"] = owner_of.get(dist_id, "")
        d["source"] = {"url": install["repo"], "signature": f"the signed git tag {install['ref']}"}
        d["install"] = install
        for key in ("commands", "guides", "sheets", "contact", "later"):
            if dist_id in parts.get(key, {}):
                d[key] = parts[key][dist_id]


def join_presets(engine: dict, parts: dict, part_ids: list[str]) -> list[dict]:
    """The engine's base presets as they are, then the public presets as personas with no module of their own."""
    presets = [copy.deepcopy(p) for p in engine.get("presets", [])]
    base_ids = {p["id"] for p in presets}
    public_ids = [p["id"] for p in parts["presets"]]
    need_numbers(parts["presets"], "preset")
    for p in parts["presets"]:
        need("number" in p, f"parts.json: preset {p['id']} has no number: no setup code could name it")
        need(p["id"] not in base_ids, f"parts.json: preset {p['id']} has the id of one of the engine's presets")
        named = [(key, x) for key in ("parts", "parts_with_agents") for x in p.get(key, [])]
        for key, x in named:
            need(x in part_ids, f"parts.json: preset {p['id']}: {key} names {x!r}, which is no part")
        fallback = p.get("without_agents")
        need(not fallback or fallback in public_ids,
             f"parts.json: preset {p['id']}: without_agents names {fallback!r}, no public preset")
        preset = {"id": p["id"], "name": p["labels"]["en"]["name"], "description": p["labels"]["en"]["description"],
                  "kind": "persona", "modules": [], "audience": "public", "number": p["number"],
                  "parts": p.get("parts", []),
                  "parts_with_agents": p.get("parts_with_agents", []), "labels": p["labels"]}
        preset.update({key: p[key] for key in ("without_agents", "team") if p.get(key)})
        presets.append(preset)
    return presets


def join(engine: dict, parts: dict, at: str) -> dict:
    """The public catalogue from the engine's catalogue and the typed source. Pure: no clock, no file."""
    need(engine.get("schema") == "catalogue/v1", f"the engine's catalogue is {engine.get('schema')!r}, not catalogue/v1")
    part_ids = [p["id"] for p in parts["parts"]]
    need(len(set(part_ids)) == len(part_ids), "parts.json: a part id is used twice")
    dists = {d["id"]: copy.deepcopy(d) for d in engine.get("distributions", [])}
    bricks = join_bricks(parts, dists)
    join_installs(parts, dists, bricks)
    # the engine's modules belong to the part that ships them
    engine_brick = next((b["id"] for b in bricks if b.get("distribution") == "base"), None)
    modules = [dict(copy.deepcopy(m), brick=engine_brick) for m in engine.get("modules", [])] if engine_brick else \
        [{k: v for k, v in copy.deepcopy(m).items() if k != "brick"} for m in engine.get("modules", [])]
    rules = parts.get("rules", {})
    named = [c["part"] for c in parts.get("channels", [])] + rules.get("several_machines_add", []) + \
        rules.get("order", [])
    for x in named:
        need(x in part_ids, f"parts.json: channels or rules name {x!r}, which is no part")
    return {
        "schema": "catalogue/v1",
        "generated": {"at": at, "by": BY,
                      "from": [f"brain catalogue emit in a neutral brain ({engine.get('generated', {}).get('by', '?')})",
                               "catalogue/parts.json"]},
        "name": parts.get("name", "sigma"),
        "bricks": bricks,
        "modules": modules,
        "distributions": list(dists.values()),
        "presets": join_presets(engine, parts, part_ids),
        "channels": parts.get("channels", []),
        "rules": rules,
    }


def cross_check(parts: dict, registry: Path) -> list[str]:
    """What the registry's realisations say against the typed states: one line per disagreement."""
    try:
        import yaml
    except ImportError:
        return [f"note: PyYAML is not installed here: {registry.name} was not read"]
    entries = yaml.safe_load(registry.read_text(encoding="utf-8")) or []
    built: dict[str, int] = {}
    for e in entries:
        for r in (e.get("realized_by") or []):
            if r.get("state") == "built" and r.get("ships_in"):
                built[r["ships_in"]] = built.get(r["ships_in"], 0) + 1
    out = []
    for p in parts["parts"]:
        ships = p.get("ships_in", p["id"])
        if p["state"] == "available" and not built.get(ships):
            out.append(f"error: part {p['id']} is marked available, and the registry holds no built realisation "
                       f"shipped in {ships!r}")
        if p["state"] in ("planned", "private") and built.get(ships):
            out.append(f"note: part {p['id']} is marked {p['state']}, and the registry holds {built[ships]} built "
                       f"realisation(s) shipped in {ships!r}")
    return out or [f"registry: every available part is shipped by a built realisation ({registry.name})"]


def same(a: dict, b: dict) -> bool:
    """Two documents equal but for the time they were generated at."""
    x, y = copy.deepcopy(a), copy.deepcopy(b)
    x.get("generated", {}).pop("at", None)
    y.get("generated", {}).pop("at", None)
    return x == y


def build(args, old: dict | None) -> dict:
    """The document to write: the sources read and joined, the registry cross-checked, the date kept when nothing
    else changed."""
    parts = json.loads(Path(args.parts).read_text(encoding="utf-8-sig"))
    if args.engine_catalogue:
        engine = json.loads(Path(args.engine_catalogue).read_text(encoding="utf-8-sig"))
    else:
        engine = neutral_emit(args.brain)
    now = datetime.datetime.now(datetime.timezone.utc).strftime("%Y-%m-%dT%H:%M:%SZ")
    doc = join(engine, parts, args.at or now)
    if old is not None and same(old, doc) and not args.at:
        doc["generated"]["at"] = old["generated"]["at"]
    if args.registry:
        lines = cross_check(parts, Path(args.registry))
        print("\n".join(lines))
        need(not any(line.startswith("error:") for line in lines), "the registry disagrees with parts.json")
    return doc


def write(args, out: Path, doc: dict) -> int:
    """The file written, through brain catalogue validate unless told not to: a refused document replaces nothing."""
    text = json.dumps(doc, ensure_ascii=False, indent=2) + "\n"
    if args.no_validate:
        out.write_text(text, encoding="utf-8", newline="\n")
        return 0
    tmp = out.with_suffix(".json.new")
    tmp.write_text(text, encoding="utf-8", newline="\n")
    code, said = run([args.brain, "catalogue", "validate", str(tmp)])
    if code != 0:
        tmp.unlink(missing_ok=True)
        print(f"refused: brain catalogue validate (exit {code}): {said.strip()[-600:]}", file=sys.stderr)
        return 1
    tmp.replace(out)
    return 0


def main(argv: list[str] | None = None) -> int:
    ap = argparse.ArgumentParser(description="Produce Sigma's public catalogue (catalogue/v1).")
    ap.add_argument("--brain", default="brain", help="the brain command that emits and validates (default: brain)")
    ap.add_argument("--parts", default=str(HERE / "parts.json"))
    ap.add_argument("--out", default=str(HERE.parent / "catalogue.json"))
    ap.add_argument("--engine-catalogue", help="an engine catalogue emitted elsewhere, in place of the neutral emit")
    ap.add_argument("--registry", help="the module registry (modules.yaml) to cross-check the states against")
    ap.add_argument("--at", help="the generated.at to write (default: now, or the file's when nothing else changed)")
    ap.add_argument("--check", action="store_true", help="write nothing: exit 1 when the file is not current")
    ap.add_argument("--no-validate", action="store_true", help="skip brain catalogue validate (a machine without it)")
    args = ap.parse_args(argv)
    out = Path(args.out)
    try:
        old = json.loads(out.read_text(encoding="utf-8-sig")) if out.is_file() else None
        doc = build(args, old)
    except Refused as exc:
        print(f"refused: {exc}", file=sys.stderr)
        return 1
    except (OSError, ValueError, KeyError) as exc:
        print(f"refused: {type(exc).__name__}: {exc}", file=sys.stderr)
        return 1
    if args.check:
        current = old is not None and same(old, doc)
        print(f"{out.name}: {'current' if current else 'not current (run produce.py)'}",
              file=sys.stdout if current else sys.stderr)
        return 0 if current else 1
    if write(args, out, doc) != 0:
        return 1
    print(summary(out, doc, validated=not args.no_validate))
    return 0


def summary(out: Path, doc: dict, validated: bool) -> str:
    states = {s: sum(1 for b in doc["bricks"] if b["state"] == s) for s in STATES}
    public = sum(1 for p in doc["presets"] if p.get("audience") == "public")
    return (f"{out.name}: {len(doc['bricks'])} part(s) ({', '.join(f'{n} {s}' for s, n in states.items())}), "
            f"{len(doc['modules'])} module(s), {len(doc['distributions'])} distribution(s), "
            f"{public} public preset(s); validated: {'yes' if validated else 'no'}")


if __name__ == "__main__":
    sys.exit(main())
