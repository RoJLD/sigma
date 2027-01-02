# La liste de contrôles de sécurité

*[In English](#in-english)*

216 points à vérifier sur vos apps, vos machines, vos comptes et vos agents, rangés en trois niveaux. La liste est
vierge : elle ne dit rien de l'installation de ses auteurs.

| Niveau | Pour quoi | Points |
|---|---|---|
| 1 Socle | tout ce qui tourne | 82 |
| 2 Renforcé | ce qui sort du PC ou garde des données personnelles | 102 |
| 3 Sensible | l'argent, la santé, les secrets | 32 |

## S'en servir

1. Ouvrez [`controles.md`](controles.md) et choisissez le niveau de chaque chose : la règle est en tête de page.
2. Commencez par le niveau 1, pour ce que vous avez. Un point qui ne vous concerne pas se laisse de côté.
3. Gardez vos réponses **dans un endroit privé** : une liste remplie montre où vous êtes vulnérable.

Cocher une case ne prouve rien à soi seul, et cette liste ne remplace pas un audit.

## Les fichiers

| Fichier | Ce que c'est |
|---|---|
| [`controles.md`](controles.md) | la liste à lire et à cocher, produite par `render.py` |
| `controls.json` | la même, pour un programme (`sigma.controls/v1`) ; chaque `state` y vaut `unknown` |
| `render.py` | produit la page, et vérifie avec `--check` qu'aucun des deux fichiers n'a été modifié à la main |

`controls.json` est une copie faite par un outil depuis le standard d'origine, qui reste privé avec ses réponses. Une
correction se propose par un ticket, pas en modifiant ce fichier.

Les références aux normes sont une aide. Celles d'OWASP ASVS et TCASVS viennent de leur texte ; les autres sont citées de
mémoire, et la page le dit.

## In English

216 points to check on your apps, machines, accounts and agents, at three levels. The list is in French only, and blank: it
says nothing of its authors' own set-up. Read [`controles.md`](controles.md), pick a level for each thing, start with level
1, and keep your answers private: a filled list shows where you are weak. It is no audit. `controls.json` is the same for a
program, a copy made by a tool: do not edit it here.
