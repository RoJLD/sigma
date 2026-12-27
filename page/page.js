/* The page reads well without this file. It adds the questionnaire's answer, one system's commands at a time, the
   tour's buttons and the copy buttons. It calls no host and stores nothing. */
"use strict";
/* Pure: three answers in, a sum of parts out. */
function sigmaSetup(data, a) {
  const agents = a.agents !== "none", asked = data.presets[a.preset];
  const shown = !agents && asked.without_agents ? data.presets[asked.without_agents] : asked;
  const want = new Set([...shown.parts, ...(agents ? shown.with_agents : []), ...(a.machines !== "one" ? data.several : [])]);
  const open = data.parts.filter((p) => p.state !== "private");
  const terms = open.filter((p) => want.has(p.id)), brain = want.has("brain"), notes = [];
  if (!agents && asked.with_agents.includes("brain")) notes.push("no_agents");
  if (brain && a.agents === "local") notes.push("local");
  if (brain && asked.team) notes.push("team");
  if (!terms.some((p) => p.state === "available")) notes.push("empty");
  return { name: shown.name, terms, notes, brain, team: brain && asked.team,
           left: open.filter((p) => !want.has(p.id) && (agents || p.id !== "brain")) };
}
if (typeof module !== "undefined") module.exports = sigmaSetup;

if (typeof document !== "undefined") {
  const $ = (id) => document.getElementById(id), all = (q) => [...document.querySelectorAll(q)];
  const data = JSON.parse($("data").textContent), say = data.say;
  const el = (tag, cls, ...kids) => { const e = document.createElement(tag); if (cls) e.className = cls; e.append(...kids); return e; };
  const pill = (s) => el("span", "pill " + data.states[s][0], data.states[s][1]);

  const answer = () => {
    const s = sigmaSetup(data, Object.fromEntries(new FormData($("quiz"))));
    const list = el("ul", "", ...s.terms.map((p) => el("li", "", el("div", "h", el("span", "", p.name), pill(p.state)), el("p", "", p.now))));
    const box = [el("div", "", el("div", "lbl", say.start), el("div", "name", s.name)),
                 el("div", "sum", el("b", "", "Σ"), "= " + (s.terms.map((p) => p.short).join(" + ") || "∅")), list,
                 ...s.notes.map((n) => el("p", "note", say[n]))];
    if (s.brain) { const go = el("a", "btn primary", say.install); go.href = "#install"; box.push(go); }
    if (s.left.length) box.push(el("p", "fine left", el("span", "", say.left), ...s.left.map((p) => el("span", "", p.short + " ", pill(p.state)))));
    $("result").replaceChildren(...box);
    all(".team").forEach((e) => { e.textContent = s.team ? " --kind team" : ""; });
  };
  $("quiz").addEventListener("change", answer);
  $("quiz").addEventListener("submit", (e) => e.preventDefault());
  answer();

  const systems = all(".os"), me = /Mac/i.test(navigator.platform) ? "os-macos" : /Linux/i.test(navigator.platform) ? "os-linux" : "os-windows";
  const tabs = systems.map((o) => { const b = el("button", "", o.querySelector("h4").textContent); b.type = "button"; b.addEventListener("click", () => pick(o.id)); return b; });
  const pick = (id) => systems.forEach((o, i) => { o.hidden = o.id !== id; tabs[i].setAttribute("aria-pressed", String(o.id === id)); });
  systems.forEach((o) => { o.querySelector("h4").hidden = true; });
  $("osgroup").append(...tabs); $("osgroup").hidden = false; pick(me);

  /* The commands without their comments, or the whole prompt. */
  all(".copy").forEach((b) => {
    b.hidden = false;
    b.addEventListener("click", async () => {
      const pre = b.parentElement.querySelector("pre").cloneNode(true);
      pre.querySelectorAll(".c").forEach((c) => c.remove());
      const text = pre.id === "ask" ? pre.textContent : pre.textContent.split("\n").map((l) => l.trimEnd()).filter(Boolean).join("\n");
      let told = say.copied;
      try { await navigator.clipboard.writeText(text); } catch { told = say.select; }
      b.textContent = told; setTimeout(() => { b.textContent = say.copy; }, 2200);
    });
  });

  const track = $("track"), slides = [...track.children], dots = [...$("dots").children];
  let cur = 0, settle = 0;
  const mark = () => dots.forEach((d, i) => d.setAttribute("aria-current", String(i === cur)));
  const go = (i) => {
    cur = Math.max(0, Math.min(slides.length - 1, i));
    track.scrollTo({ left: slides[cur].offsetLeft - track.offsetLeft, behavior: matchMedia("(prefers-reduced-motion: reduce)").matches ? "auto" : "smooth" });
    mark();
  };
  dots.forEach((d, i) => d.addEventListener("click", () => go(i)));
  $("prev").addEventListener("click", () => go(cur - 1));
  $("next").addEventListener("click", () => go(cur + 1));
  track.addEventListener("keydown", (e) => { const step = { ArrowRight: 1, ArrowLeft: -1 }[e.key]; if (step) { e.preventDefault(); go(cur + step); } });
  track.addEventListener("scroll", () => {
    clearTimeout(settle);
    settle = setTimeout(() => {
      const gap = slides.map((s) => Math.abs(s.offsetLeft - track.offsetLeft - track.scrollLeft));
      cur = gap.indexOf(Math.min(...gap)); mark();
    }, 160);
  });
  mark();
}
