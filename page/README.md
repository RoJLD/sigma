# Sigma's landing page

The page of Sigma, built from its public catalogue (`../manager/catalogue.json`). It is not online yet.

```bash
python build.py                     # a preview in site/: it says so, and asks not to be indexed
python -m http.server -d site 8000  # then open http://localhost:8000
python build.py --publish           # the public version, refused while waits.json holds a gesture not done
```

| File | What it is |
|---|---|
| `page.html` | the template: `[[French\|\|English]]` texts, `{{slot}}` filled from the catalogue |
| `texts.json` | the texts repeated or read by the script: states, details of a part, questions, links |
| `page.css`, `page.js` | the look; the questionnaire's answer, the system tabs, the tour and the copy buttons |
| `waits.json` | what must be true before publication, each the owner's gesture |
| `build.py` | the build and its checks, standard library only |
| `fonts/` | the typefaces the page serves, each with its licence (OFL) |
| `site/` | the result, ignored by git: `index.html` (French), `en.html`, the styles, the script, the fonts |

A part's name, role, state and channel, the starting points, the version and the repository come from the catalogue.
The build refuses when a part's state changes, because the prose says that one part can be downloaded today.

## The day it goes online

`waits.json` says what is left; setting a gesture to done is the owner's. Then, from the repository's root:

1. `python page/build.py --publish --out docs`, and an empty `docs/.nojekyll`; commit and push.
2. In its settings, Pages: « Deploy from a branch », `main`, `/docs`. This is the gesture that puts the page online.

The page loads nothing from another host and stores nothing: its own policy (`Content-Security-Policy`) forbids it and
the build checks it. Without JavaScript everything reads except the questionnaire's answer.

Compared with the prototype of 2026-12-22: the simulated Manager and the setup code are left out, because neither can be
used yet, and no text is marked « to decide ». The commands end with the git commit and `brain check` of the guide.
