"""Sigma's landing page, built from the public catalogue.

    python build.py [--out site] [--catalogue ../manager/catalogue.json] [--publish]

Writes a static site: ``index.html`` (French), ``en.html``, ``page.css``, ``page.js`` and ``fonts/``. A part's name, role,
state and channel, the starting points, the version and the repository come from the catalogue; the rest is typed once,
in both languages, in ``page.html`` (``[[French||English]]``, ``{{slot}}``) and ``texts.json``.

By default the pages are a preview: they say so and ask search engines not to index them. ``--publish`` drops both, and
refuses while ``waits.json`` holds a gesture not done. Standard library only. Exit 0 when written, 1 when refused.
"""

from __future__ import annotations

import argparse
import html
import json
import re
import shutil
import sys
from pathlib import Path

HERE = Path(__file__).resolve().parent
CATALOGUE = HERE.parent / "manager" / "catalogue.json"
LANGS = ("fr", "en")
PAGES = {"fr": "index.html", "en": "en.html"}
CLS = {"available": "ok", "preparation": "pre", "planned": "plan", "private": "priv"}
# The page's prose is written for these states ("one can be downloaded today"). When they change, it must be read again.
PROSE_STATES = {"brain": "available", "hub": "preparation", "apps": "preparation", "mesh": "planned", "lab": "private"}


class Refused(Exception):
    """A source that does not hold: said in one line, exit 1."""


def need(condition: bool, message: str) -> None:
    if not condition:
        raise Refused(message)


def load(path: Path) -> dict:
    return json.loads(path.read_text(encoding="utf-8-sig"))


def check_sources(cat: dict, texts: dict) -> None:
    need(cat.get("schema") == "catalogue/v1", f"the catalogue is {cat.get('schema')!r}, not catalogue/v1")
    states = {b["id"]: b["state"] for b in cat["bricks"]}
    need(states == PROSE_STATES, f"the parts' states changed ({states}): read page.html again, then update PROSE_STATES")
    need(set(texts["parts"]) == set(states), "texts.json: parts do not match the catalogue's")
    public = {p["id"] for p in cat["presets"] if p.get("audience") == "public"}
    need(set(texts["preset_order"]) == public, "texts.json: preset_order does not match the catalogue's public presets")


def label_cells(page: str) -> str:
    """Each table cell carries its column's title, which a phone shows in place of the header row."""
    def table(m: re.Match) -> str:
        heads = re.findall(r"<th>(.*?)</th>", m.group(0))
        return re.sub(r"<tr>\s*(<td.*?)</tr>", lambda r: "<tr>" + "".join(
            f'<td data-l="{html.escape(h)}"{cell}' for h, cell in zip(heads, r.group(1).split("<td")[1:], strict=True)) + "</tr>",
            m.group(0), flags=re.S)
    return re.sub(r"<table.*?</table>", table, page, flags=re.S)


class Page:
    """One language's page: every slot of the template, from the catalogue and the texts."""

    def __init__(self, cat: dict, texts: dict, lang: str):
        self.cat, self.x, self.lang, self.i = cat, texts, lang, LANGS.index(lang)
        self.bricks = cat["bricks"]
        dist = next(d for d in cat["distributions"] if d.get("brick") == "brain")
        self.install = dist["install"]
        self.version, self.tag = dist["version"], self.install["ref"]
        self.repo = self.install["repo"].removesuffix(".git")

    def t(self, pair: list, at: int = 0) -> str:
        """The language's text of [fr, en], or of the pair that starts at ``at``."""
        return self.fill(pair[at + self.i])

    def fill(self, s: str) -> str:
        return (s.replace("{{version}}", self.version).replace("{{tag}}", self.tag).replace("{{repo}}", self.repo)
                .replace("{{security}}", self.security()))

    def say(self, fr: str, en: str) -> str:
        return (fr, en)[self.i]

    def pill(self, state: str) -> str:
        return f'<span class="pill {CLS[state]}">{self.t(self.x["states"][state])}</span>'

    def blob(self, path: str) -> str:
        return f"{self.repo}/blob/{self.tag}/{path}"

    def security(self) -> str:
        """The security policy at ``main``, not at the tag: a reader needs the one in force, and older tags hold none."""
        return f"{self.repo}/blob/main/SECURITY.md"

    def terms(self) -> str:
        return "".join(
            f'<li><a href="#b-{b["id"]}"><span class="op">{"+" if n else "="}</span><span class="nm">'
            f'{b["labels"][self.lang]["short"]}<sub>{n + 1}</sub></span>{self.pill(b["state"])}</a></li>'
            for n, b in enumerate(self.bricks))

    def tally(self) -> str:
        counts = "".join(f'<span>{sum(b["state"] == s for b in self.bricks)} {self.pill(s)}</span>' for s in CLS)
        return f'<span>{self.say("Aujourd’hui :", "Today:")}</span>{counts}'

    def legend(self) -> str:
        return "".join(f"<li>{self.pill(s)}<span>{self.t(self.x['states'][s], 2)}</span></li>" for s in CLS)

    def ledger(self) -> str:
        out = []
        for n, b in enumerate(self.bricks):
            label, own = b["labels"][self.lang], self.x["parts"][b["id"]]
            meta = "".join(f"<span>{self.t(m)}</span>" for m in own["meta"])
            out.append(f'<article class="brick" id="b-{b["id"]}"><div class="idx">{n + 1}</div><div><h3>{label["name"]}</h3>'
                       f'<p class="role">{label["role"]}</p></div><p class="detail">{self.t(own["detail"])}</p>'
                       f'<div class="meta">{self.pill(b["state"])}{meta}</div></article>')
        return "\n".join(out)

    def quiz(self) -> str:
        presets = {p["id"]: p["labels"][self.lang]["description"] for p in self.cat["presets"] if p.get("audience") == "public"}
        out = []
        for n, q in enumerate(self.x["questions"]):
            options = [(o[0], self.t(o, 1)) for o in q["o"]] if "o" in q else [(p, presets[p]) for p in self.x["preset_order"]]
            rows = "".join(
                f'<label for="q-{q["id"]}-{v}"><input type="radio" id="q-{q["id"]}-{v}" name="{q["id"]}" value="{v}"'
                f'{" checked" if k == 0 else ""}><span>{text}</span></label>' for k, (v, text) in enumerate(options))
            out.append(f'<fieldset><legend><span class="n">{n + 1}.</span>{self.t(q["q"])}</legend>'
                       f'<div class="opts">{rows}</div></fieldset>')
        return "".join(out)

    def flow(self) -> str:
        return "".join(f'<div{" class=act" if n > 2 else ""}>{self.t(s)}<small>{self.t(s, 2)}</small></div>'
                       for n, s in enumerate(self.x["flow"]))

    def command_lines(self) -> dict[str, list[tuple[str, str]]]:
        """The commands of the engine's own guide at the tag, as (command, comment). ``{team}`` is the questionnaire's."""
        inst, you = self.install, self.say("Votre nom", "Your Name")
        needs = {n["tool"]: n for n in inst["needs"]}
        apt = " ".join(sorted({p for n in needs.values() for p in n["packages"]["apt-get"]}, key=lambda p: (p == "git", p)))
        home = '"$HOME\\' + inst["dir"]
        script = f'powershell -NoProfile -ExecutionPolicy Bypass -File {home}\\packages\\brain\\installer\\install.ps1"'
        plan, wizard = self.say("le plan", "the plan"), self.say("l’assistant", "the wizard")
        window = self.say("# ouvrez une nouvelle fenêtre PowerShell", "# open a new PowerShell window")
        keep = self.say("# puis gardez-le dans git", "# then keep it in git")
        by_hand = [("python3 -m venv ~/.brain/venv", ""),
                   (f'~/.brain/venv/bin/pip install "brain @ git+{inst["repo"]}@{self.tag}#subdirectory=packages/brain"', ""),
                   ("mkdir -p ~/.local/bin && ln -sf ~/.brain/venv/bin/brain ~/.local/bin/brain", "")]
        git = [("", keep), ("git init", ""), ("git add -A", ""), ('git commit -m "my brain"', "")]
        return {
            "windows": [(f"winget install {needs['python']['winget']}", ""), (f"winget install {needs['git']['winget']}", ""),
                        ("", window), (f'git clone {inst["repo"]} {home}"', ""),
                        (f'git -C {home}" switch --detach {self.tag}', ""), (script, plan), (script + " -Apply", ""),
                        (f'git -C {home}" switch -', ""), ("", window),
                        (f'brain init "$HOME\\my-brain" --owner "{you}" --interactive{{team}}', wizard),
                        *git[:1], ('cd "$HOME\\my-brain"', ""), *git[1:], ("brain check", "")],
            "linux": [(f"sudo apt-get install -y {apt}", ""), *by_hand, ("exec bash -l", ""),
                      (f'brain init ~/my-brain --owner "{you}" --interactive{{team}}', wizard),
                      *git[:1], ("cd ~/my-brain", ""), *git[1:], ("brain check", "")],
            "macos": [*by_hand[:2], (f'~/.brain/venv/bin/brain init ~/my-brain --owner "{you}" --interactive{{team}}', wizard),
                      *git[:1], ("cd ~/my-brain", ""), *git[1:], ("~/.brain/venv/bin/brain check", "")],
        }

    def commands(self) -> str:
        names, out = {"windows": "Windows", "linux": "Linux", "macos": "macOS"}, []
        for os_id, lines in self.command_lines().items():
            rows = []
            for command, note in lines:
                row = html.escape(command, quote=False).replace("{team}", '<span class="team"></span>')
                if note:
                    note = note if note.startswith("#") else f"# {note}"
                    row += f'{"   " if command else ""}<span class="c">{note}</span>'
                rows.append(row)
            out.append(f'<div class="os" id="os-{os_id}"><h4>{names[os_id]}</h4><p class="fine">{self.t(self.x["os"][os_id])}</p>'
                       f'<div class="term"><button class="copy" type="button" hidden>{self.t(self.x["result"]["copy"])}</button>'
                       f'<pre tabindex="0">{chr(10).join(rows)}</pre></div></div>')
        return "\n".join(out)

    def channels(self) -> str:
        names = {b["id"]: b["labels"][self.lang]["name"] for b in self.bricks}
        none = self.say("aucun", "none")
        rows = "".join(
            f'<tr><td>{names[c["part"]]}</td>'
            + (f'<td>{c["today"][self.lang]}</td>' if c["today"] else f'<td class="no">{none}</td>')
            + f'<td>{c["proposed"][self.lang]}</td></tr>' for c in self.cat["channels"])
        head = "".join(f"<th>{h}</th>" for h in (self.say("Quoi", "What"), self.say("Aujourd’hui", "Today"), self.say("Ensuite", "Next")))
        return f"<thead><tr>{head}</tr></thead><tbody>{rows}</tbody>"

    def cards(self, rows: list) -> str:
        out = []
        for r in rows:
            body = f"<h3>{self.t(r)}</h3><p>{self.t(r, 2)}</p>"
            href = self.fill(r[4])
            if href and not href.startswith("https:"):
                href = self.blob(href)
            out.append(f'<a href="{href}">{body}</a>' if href else f'<div>{body}{self.pill("planned")}</div>')
        return "".join(out)

    def ask(self) -> str:
        return self.t(self.x["ask"]).replace("{{read}}", "\n".join(self.blob(p) for p in self.x["ask_reads"]))

    def data(self) -> str:
        """What page.js needs to answer the questionnaire, as JSON that cannot close its own script element."""
        doc = {
            "parts": [{"id": b["id"], "state": b["state"], **{k: b["labels"][self.lang][k] for k in ("name", "short", "now")}}
                      for b in self.bricks],
            "presets": {p["id"]: {"name": p["labels"][self.lang]["name"], "parts": p["parts"], "with_agents": p["parts_with_agents"],
                                  "without_agents": p.get("without_agents", ""), "team": bool(p.get("team"))}
                        for p in self.cat["presets"] if p.get("audience") == "public"},
            "several": self.cat["rules"]["several_machines_add"],
            "states": {s: [CLS[s], self.t(self.x["states"][s])] for s in CLS},
            "say": {k: self.t(v) for k, v in self.x["result"].items()},
        }
        return json.dumps(doc, ensure_ascii=False).replace("<", "\\u003c")

    def render(self, template: str, preview: bool) -> str:
        slots = {k: getattr(self, k) for k in ("terms", "tally", "legend", "ledger", "quiz", "flow", "commands", "channels", "ask")}
        slots.update(doclist=lambda: self.cards(self.x["docs"]), comlist=lambda: self.cards(self.x["community"]),
                     lang=lambda: self.lang, version=lambda: self.version, tag=lambda: self.tag, repo=lambda: self.repo,
                     security=self.security)
        blocks = re.compile(r"<!-- preview -->(.*?)<!-- /preview -->\n?", re.S)
        out = blocks.sub(lambda m: m.group(1) if preview else "", template)
        out = re.sub(r"\[\[(.*?)\|\|(.*?)\]\]", lambda m: m.group(1 + self.i), out, flags=re.S)
        for lang in LANGS:
            out = out.replace(f"{{{{current:{lang}}}}}", ' aria-current="page"' if lang == self.lang else "")
        out = re.sub(r"\{\{pill:(\w+)\}\}", lambda m: self.pill(m.group(1)), out)
        out = re.sub(r"\{\{(\w+)\}\}", lambda m: slots[m.group(1)]() if m.group(1) in slots else m.group(0), out)
        left = re.findall(r"\{\{(?!data).*?\}\}|\[\[|\]\]|\|\|", out)
        need(not left, f"page.html: unfilled {left[:3]}")
        out = label_cells(out).replace("{{data}}", self.data())  # last: its JSON may hold the template's own marks
        return re.sub(r"(?<=[^\W\d_])'(?=[^\W\d_])", "’", out)  # one apostrophe, whatever the source typed


def check_output(out: Path) -> None:
    """No request to another host: the pages load only files that stand beside them. Links may leave; loads may not."""
    for page in PAGES.values():
        text = (out / page).read_text(encoding="utf-8")
        for tag, ref in re.findall(r'<(script|link|img|source|iframe|video|audio)\b[^>]*?\b(?:src|href)="([^"]*)"', text):
            need(ref.startswith("data:") or (out / ref).is_file(), f"{page}: <{tag}> loads {ref!r}, which is not beside the page")
        need(not re.search(r'\sstyle="|\son\w+="', text), f"{page}: an inline style or handler, which its own policy blocks")
        ids = re.findall(r'\sid="([^"]+)"', text)
        need(len(ids) == len(set(ids)), f"{page}: an id used twice")
        for anchor in re.findall(r'href="#([^"]+)"', text):
            need(anchor in ids, f"{page}: a link to #{anchor}, which is not on the page")
    css = (out / "page.css").read_text(encoding="utf-8")
    for ref in re.findall(r'url\("?([^")]+)"?\)', css) + re.findall(r'@import\s+"?([^";]+)', css):
        need((out / ref).is_file(), f"page.css loads {ref!r}, which is not beside it")
    need(not re.search(r"fetch\(|XMLHttpRequest|sendBeacon|WebSocket|EventSource|import\(|https?:", (out / "page.js").read_text(encoding="utf-8")),
         "page.js can call another host")


def build(out: Path, catalogue: Path, publish: bool) -> str:
    cat, texts, waits = load(catalogue), load(HERE / "texts.json"), load(HERE / "waits.json")["waits"]
    check_sources(cat, texts)
    waiting = [w for w in waits if w["done"] is not True]
    if publish:
        need(not waiting, "not ready to publish: " + "; ".join(f"{w['id']} ({w['what']})" for w in waiting))
    template = (HERE / "page.html").read_text(encoding="utf-8")
    pages = {name: Page(cat, texts, lang).render(template, preview=not publish) for lang, name in PAGES.items()}
    (out / "fonts").mkdir(parents=True, exist_ok=True)
    for name, text in pages.items():
        (out / name).write_text(text, encoding="utf-8", newline="\n")
    for name in ("page.css", "page.js"):
        (out / name).write_text((HERE / name).read_text(encoding="utf-8"), encoding="utf-8", newline="\n")
    for font in sorted((HERE / "fonts").iterdir()):  # the OFL texts travel with the fonts they cover
        shutil.copyfile(font, out / "fonts" / font.name)
    check_output(out)
    state = "for publication" if publish else f"a preview; {len(waiting)} gesture(s) before publication: " + ", ".join(w["id"] for w in waiting)
    return f"{out}: {', '.join(PAGES.values())}, engine {Page(cat, texts, 'en').version}, {state}"


def main(argv: list[str] | None = None) -> int:
    ap = argparse.ArgumentParser(description="Build Sigma's landing page from the public catalogue.")
    ap.add_argument("--out", default=str(HERE / "site"), help="the folder to write (default: site, ignored by git)")
    ap.add_argument("--catalogue", default=str(CATALOGUE))
    ap.add_argument("--publish", action="store_true", help="the public version: refused while waits.json holds a gesture not done")
    args = ap.parse_args(argv)
    try:
        print(build(Path(args.out), Path(args.catalogue), args.publish))
    except Refused as exc:
        print(f"refused: {exc}", file=sys.stderr)
        return 1
    except (OSError, ValueError, KeyError, StopIteration) as exc:
        print(f"refused: {type(exc).__name__}: {exc}", file=sys.stderr)
        return 1
    return 0


if __name__ == "__main__":
    sys.exit(main())
