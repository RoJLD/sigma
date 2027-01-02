# Sigma

*[In English](#in-english)*

Sigma, un nom de travail : des briques qui tournent chacune seule et qui s'additionnent. Une seule s'installe
aujourd'hui, le Cerveau, qui donne à vos agents de code des règles, une mémoire et un backlog. Il vit dans
[son propre dépôt](https://github.com/RoJLD/brain).

Ce dépôt contient l'entrée de Sigma :

| Dossier | Ce que c'est |
|---|---|
| [`manager/`](manager/README.md) | le Gestionnaire : il demande ce qui vous amène, regarde la machine, montre son plan, puis installe sur votre oui. Son catalogue public y est aussi |
| [`page/`](page/README.md) | la page d'accueil, en français et en anglais, construite depuis ce catalogue. Elle n'est pas encore en ligne |
| [`security/`](security/README.md) | la liste vierge des contrôles de sécurité : 216 points à vérifier chez vous, sur trois niveaux |
| `tests/` | les essais des trois |

Voir le plan, sans rien changer à la machine :

```bash
git clone https://github.com/RoJLD/sigma.git && cd sigma
sh manager/manager.sh -Preset agent-pilot                                               # Linux
powershell -NoProfile -ExecutionPolicy Bypass -File manager\manager.ps1                 # Windows
```

L'installation complète a été essayée sous Linux. Sous Windows, elle ne l'a été que contre une brique factice.

- Une question, un retour : [les discussions du Cerveau](https://github.com/RoJLD/brain/discussions).
- Une faille : [la procédure](https://github.com/RoJLD/brain/blob/main/SECURITY.md), jamais les détails dans un ticket public.
- Licence : MIT, pour ce dépôt. Le Cerveau a
  [la sienne](https://github.com/RoJLD/brain/blob/main/packages/brain/LICENSE), et les polices de la page sont sous
  licence OFL (`page/fonts/`).

## In English

Sigma, a working name: parts that each run alone and add up. One installs today, the Brain, which gives your coding
agents rules, a memory and a backlog. It lives in [its own repository](https://github.com/RoJLD/brain).

This repository holds the way into Sigma:

| Folder | What it is |
|---|---|
| [`manager/`](manager/README.md) | the Manager: it asks what brings you, looks at the machine, shows its plan, then installs on your yes. Its public catalogue is there too |
| [`page/`](page/README.md) | the landing page, in French and English, built from that catalogue. It is not online yet |
| [`security/`](security/README.md) | the blank list of security controls: 216 points to check at home, at three levels (in French) |
| `tests/` | the tests of the three |

See the plan, with nothing changed on the machine: the commands above. The whole install was tried on Linux. On Windows
it was tried against a fake part only.

- A question, a field report: [the Brain's discussions](https://github.com/RoJLD/brain/discussions).
- A vulnerability: [the procedure](https://github.com/RoJLD/brain/blob/main/SECURITY.md), never the details in a public issue.
- Licence: MIT, for this repository. The Brain has [its own](https://github.com/RoJLD/brain/blob/main/packages/brain/LICENSE), and the
  page's typefaces are under the OFL (`page/fonts/`).

## Tests

```bash
python -m pip install pytest "brain @ git+https://github.com/RoJLD/brain.git@v0.14.0#subdirectory=packages/brain"
python -m pytest tests
```

They need Git and PowerShell; without PowerShell the Manager's are skipped. Nothing is installed on the machine beyond
that line: the part they install is a fake one.
