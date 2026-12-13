# NandGame — de la porte NAND à la bascule D

Jeu en ligne [nandgame.com](https://nandgame.com) : on construit un ordinateur en partant d'une seule porte, la NAND.
Objectif ici : comprendre comment on fabrique une **mémoire** à partir de portes logiques, jusqu'à la bascule D,
la brique de base de tout circuit synchrone (et de tous les `always_ff` de ce dépôt).

## Partie Memory : la progression

| Niveau | Composants utilisés | NAND au total | Ce que j'en retiens |
| --- | --- | --- | --- |
| SR Latch | 2 NAND | 2 | Deux NAND rebouclées l'une sur l'autre : la boucle *mémorise* un bit |
| D Latch | 4 NAND + 1 inverseur | 5 | On ajoute une commande `st` : la sortie recopie `d` tant que `st` = 1, puis garde la valeur |
| Data Flip-Flop | 2 D latch + 1 AND + 1 inverseur | 13 | Deux latches en série (maître et esclave) : la valeur ne change qu'au front d'horloge |
| Register (2 bits) | 2 DFF | 26 | Un registre = des bascules D côte à côte, une par bit |

*Total NAND calculé en comptant 1 NAND pour un inverseur et 2 pour un AND.*

## 1. SR Latch : la mémoire la plus simple

![SR Latch](img/nandgame_sr_latch.png)

Deux portes NAND dont la sortie de chacune revient sur une entrée de l'autre. Cette **boucle** est ce qui crée la mémoire :
une fois que la sortie vaut 1, elle se maintient elle-même.

- `s` = 1, `r` = 0 → la sortie passe à 1 (*set*) ;
- `s` = 0, `r` = 1 → la sortie passe à 0 (*reset*) ;
- `s` = 1, `r` = 1 → la sortie garde sa valeur précédente.

Le cas `s` = `r` = 0 n'est pas utilisé : c'est la combinaison qu'on s'interdit.

## 2. D Latch : mémoriser une donnée sur commande

![D Latch](img/nandgame_d_latch.png)

Le SR latch a deux entrées peu pratiques. Le D latch n'en a qu'une pour la donnée (`d`) et une pour l'ordre de mémoriser (`st`) :
- `st` = 1 : la sortie suit `d` (le latch est *transparent*) ;
- `st` = 0 : la sortie reste figée sur la dernière valeur.

Les deux NAND du bas et l'inverseur fabriquent `s` et `r` à partir de `d` et `st` : quand `st` = 0, ils envoient « garder » au SR latch, et la combinaison interdite ne peut plus arriver.

**Le défaut** : tant que `st` = 1, toute variation de `d` traverse jusqu'à la sortie. Dans un compteur, la sortie
repasserait aussitôt dans l'additionneur et le compteur s'emballerait pendant toute la durée de `st` = 1.

## 3. Data Flip-Flop : la bascule D maître-esclave

![Data Flip-Flop](img/nandgame_dff.png)

La solution : **deux D latch en série**, jamais transparents en même temps.
- Quand l'horloge `cl` = 1 (et `st` = 1), le premier latch (le **maître**) capture `d`, pendant que le second (l'**esclave**) reste figé ;
- quand `cl` repasse à 0, le maître se fige et l'esclave recopie sa valeur vers la sortie.

Résultat : la sortie ne change qu'**une fois par période d'horloge**, sur un front, et jamais en continu.
C'est exactement ce que décrit un `always_ff @(posedge clk)` en SystemVerilog, et ce qui permet au compteur
`count <= count + 1` de n'avancer que d'un pas par cycle.

Remarque : dans mon montage, la porte AND combine `st` et l'horloge. C'est accepté dans le jeu, mais dans un vrai
circuit on évite de mettre de la logique sur l'horloge (*clock gating*) : on place plutôt un multiplexeur devant `d`
qui reboucle la sortie quand `st` = 0. C'est le montage de mon registre 8 bits dans Tiny Logic.

## Ce que j'ai appris

- Toute mémoire numérique vient d'une **boucle** de portes logiques.
- Un latch est transparent tant que sa commande est active ; une bascule D ne réagit qu'au **front**.
- La bascule D coûte environ 13 NAND : un registre de 32 bits, c'est déjà plus de 400 NAND. D'où l'intérêt de bien
  compter les bascules qu'on crée en RTL.
