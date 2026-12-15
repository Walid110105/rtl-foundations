# Notes de travail — rtl-foundations (TP 0)

Mes réponses aux questions du TP 0 : bases de la logique numérique, installation des outils open source de conception de puces (IIC-OSIC-TOOLS, SkyWater 130 nm) et premiers blocs en SystemVerilog.

## Partie 1 — Les briques de base

### Q1 — Construire une porte NON et une porte ET avec seulement des portes NAND
- NON : un NAND avec ses deux entrées reliées. S = NAND(A, A) = non A.
- ET : un NAND suivi d'un NON (un 2e NAND dont les deux entrées sont reliées à la sortie du 1er). S = NON(NAND(A, B)).

| A | B | NAND | ET | NON A |
|---|---|------|----|-------|
| 0 | 0 | 1 | 0 | 1 |
| 0 | 1 | 1 | 0 | 1 |
| 1 | 0 | 1 | 0 | 0 |
| 1 | 1 | 0 | 1 | 0 |

### Q2 — Différence entre un latch et une bascule D ; pourquoi une bascule contient deux latchs
- Un latch est transparent : tant que son enable vaut 1, la sortie recopie l'entrée en permanence. Une bascule D ne capture l'entrée qu'à l'instant du front montant de l'horloge.
- Avec un seul latch, dans un compteur (D = Q + 1), la valeur ferait plusieurs tours pendant que l'horloge vaut 1 : le compteur avancerait de plusieurs pas au lieu d'un.
- La bascule maître-esclave fonctionne comme un sas : les deux latchs ne sont jamais ouverts en même temps, donc seule la valeur présente au front passe.

### Q3 — Combien de bascules pour compter de 0 à 9 ? Écrire 9 en binaire
- Il faut 4 bascules : une bascule stocke 1 bit, et avec 4 bits on écrit 2^4 = 16 valeurs, ce qui suffit pour 10 valeurs (0 à 9). 3 bits ne donnent que 8 valeurs.
- 9 en binaire sur 4 bits : 1001.

### Q4 — Suivre à la main l'anti-rebond d'un bouton
Contexte : un bouton « rebondit » (0, 1, 0, 1…) quand on appuie. Le circuit anti-rebond attend que le bouton soit stable pendant N cycles d'horloge avant de changer sa sortie propre btn_clean. On le suit cycle par cycle avec N = 3 ; btn_sync est le bouton vu par le circuit.

| Cycle | btn_sync | État | cnt | cnt_done | btn_clean | press_pulse |
|---|---|---|---|---|---|---|
| 0 | 0 | S_LOW | 0 | 0 | 0 | 0 |
| 1 | 1 | S_LOW | 0 | 0 | 0 | 0 |
| 2 | 0 | S_WAIT_H | 0 | 0 | 0 | 0 |
| 3 | 1 | S_LOW | 1 | 0 | 0 | 0 |
| 4 | 1 | S_WAIT_H | 0 | 0 | 0 | 0 |
| 5 | 1 | S_WAIT_H | 1 | 0 | 0 | 0 |
| 6 | 1 | S_WAIT_H | 2 | 1 | 0 | 0 |
| 7 | 1 | S_HIGH | 2 | 1 | 1 | 0 |
| 8 | 1 | S_HIGH | 0 | 0 | 1 | 1 |
| 9 | 1 | S_HIGH | 0 | 0 | 1 | 0 |

Résultat : btn_clean monte au cycle 7, soit 4 cycles après le dernier rebond (cycle 3) : 1 cycle pour que S_LOW voie le 1, plus 3 cycles d'attente (N = 3). Le rebond du cycle 2 est bien ignoré, et press_pulse ne dure qu'un cycle.

## Partie 2 — L'atelier de conception

### Q5 — Mon PC ; différence entre une image Docker et un conteneur
- PC : Lenovo LOQ, Windows 11, Intel Core i7-13650HX (14 cœurs), 16 Go de RAM, carte NVIDIA GeForce.
- Une image Docker est un modèle figé, téléchargé une fois (comme un fichier d'installation). Un conteneur est une copie de cette image en train de tourner, avec ses propres fichiers. On peut supprimer le conteneur et en recréer un depuis l'image ; ce qui n'est pas dans le dossier partagé est alors perdu.

### Q6 — Versions des outils installés

| Outil | Version |
|---|---|
| PDK | sky130A (après sak-pdk sky130A ; par défaut : ihp-sg13g2) |
| Verilator | 5.054 (2026-11-01) |
| Yosys | 0.71 |
| GTKWave | 4.0.0-prealpha |
| Magic | 8.3.706 |
| KLayout | 0.30.14 |
| LibreLane | installé dans /foss/tools/bin/librelane |
| Image Docker | hpretl/iic-osic-tools:latest, téléchargée le 04/12/2026 |

## Partie 3 — GitHub

### Q7 — Différence entre git commit et git push ; pourquoi ignorer *.fst et runs/
- git commit enregistre une version de mes fichiers sur mon PC, dans l'historique local. git push envoie les commits sur GitHub.
- Les fichiers *.fst (simulations) et le dossier runs/ (LibreLane) sont générés automatiquement : make peut les recréer. Ils sont lourds (plusieurs Mo, voire des centaines) et changent à chaque exécution : ils rempliraient l'historique pour rien.
## Partie 4 — Le compteur paramétrable

### Q8 — Le compteur cycle par cycle (WIDTH = 4, MAX = 9, en = 1, départ à 7)

| Cycle | 1 | 2 | 3 | 4 | 5 | 6 |
|---|---|---|---|---|---|---|
| count | 7 | 8 | 9 | 0 | 1 | 2 |
| tick | 0 | 0 | 1 | 0 | 0 | 0 |

- tick vaut 1 pendant le seul cycle où count = 9 : il annonce « au prochain front, je repars à 0 ».
- Un tour complet dure MAX + 1 = 10 cycles (de 0 à 9).

### Q9 — Lecture du chronogramme (docs/img/counter.png)
- tick passe à 1 à **750 ns**, au front montant où count devient 9.
- count tombe à 0 sous l'effet de clr à **890 ns** (clr monte à 880 ns, sur un front descendant, et le compteur réagit au front montant suivant).
- count ne change qu'aux fronts montants parce qu'il est écrit dans un always_ff @(posedge clk) : ce sont des bascules, qui ne regardent leurs entrées qu'au front montant. Le testbench change en et clr sur les fronts descendants exprès : les entrées sont stables une demi-période avant le front montant, donc le temps de setup est respecté et il n'y a aucune ambiguïté sur la valeur lue.

### Q10 — WIDTH = 4 et MAX = 20
- 20 s'écrit 10100 : il faut 5 bits. Sur 4 bits, on ne garde que les 4 bits de droite : MAX_V = 0100 = 4.
- Le compteur compte donc 0, 1, 2, 3, 4 puis repart à 0, sans aucun avertissement (la conversion WIDTH'(MAX) est explicite).
- Règle : WIDTH doit être au moins égal au nombre de bits de MAX, soit $clog2(MAX + 1) (5 pour 20).

## Partie 5 — Le registre à décalage

### Q11 — Prédire les bits qui sortent sur ser_out
- (a) A5 décalé à gauche : 1 0 1 0 0 1 0 1
- (b) B4 décalé à gauche : 1 0 1 1 0 1 0 0
- (c) B4 décalé à droite : 0 0 1 0 1 1 0 1

À gauche, le bit de poids fort sort en premier : on lit le mot de gauche à droite. À droite, c'est le bit de poids faible : on le lit à l'envers. La simulation donne exactement ces trois suites.

### Q12 — Pourquoi tester aussi B4 ?
A5 = 1010 0101 se lit pareil dans les deux sens : c'est un palindrome binaire. Avec A5 seul, un registre qui enverrait les bits dans le mauvais ordre passerait le test. B4 = 1011 0100 n'est pas symétrique : les deux sens donnent des suites différentes, donc l'erreur serait détectée. Un bon vecteur de test doit pouvoir faire échouer le circuit.

### Q13 — Recevoir un octet en mode SIPO
Il faut 8 cycles, un par bit. En décalant à gauche, le premier bit entré finit tout à gauche : on envoie donc d'abord le bit de poids fort de CA = 1100 1010, c'est-à-dire un 1.

## Partie 6 — L'anti-rebond

### Q14 — Pourquoi deux bascules dans le synchroniseur ?
Si le bouton change pile pendant la fenêtre setup/hold, la première bascule peut devenir métastable (ni 0 ni 1 pendant un moment). La seconde ne la lit qu'un cycle plus tard (20 ns) : la probabilité que la première hésite encore décroît très vite avec le temps et devient infime. Aucune porte entre les deux : elle mangerait une partie de ce temps, et pourrait envoyer une valeur indécise vers plusieurs bascules qui ne la liraient pas toutes pareil.

### Q15 — Décomposer les 11 cycles
11 = 2 + 1 + 8 : deux cycles de synchroniseur (les deux bascules), un cycle pour que S_LOW voie btn_sync = 1 et passe en S_WAIT_H, et huit cycles d'attente (N_CYC = 8 dans le testbench). press_pulse arrive un cycle après la montée de btn_clean, car il est lui-même calculé dans une bascule, et il dure exactement un cycle.

### Q16 — Temps de réaction dans la vraie puce
(2 + 1 + 500 000) × 20 ns ≈ 10 ms. Un humain ne remarque rien en dessous d'environ 100 ms : c'est imperceptible.

### Q17 — Pourquoi une machine de Moore ?
Dans une machine de Moore, les sorties ne dépendent que de l'état. Ici btn_clean = state_q[1] : c'est directement la sortie d'une bascule, donc stable pendant tout le cycle et sans parasite. Une machine de Mealy réagirait un cycle plus tôt, mais pourrait laisser passer les parasites de btn_sync.

### Q18 — Retrouver les 25 bascules
2 (synchroniseur sync_q) + 2 (état state_q) + 19 (temporisateur cnt_q) + 1 (clean_d) + 1 (press_pulse) = 25. Le temporisateur doit compter jusqu'à N_CYC − 1 = 499 999 : 2^18 = 262 144 ne suffit pas, 2^19 = 524 288 suffit, donc 19 bits ($clog2(N_CYC + 1)).

## Partie 7 — Du code au dessin de puce (LibreLane, SKY130)

### Q19 — Relevés du compteur (metrics.json, run du 15/12/2026)

| Grandeur | Clé dans metrics.json | Ma valeur | Attendu |
|---|---|---|---|
| Nombre de cellules | design__instance__count | 428 | plus de 31 |
| Surface des cellules (µm²) | design__instance__area | 3 578,43 | quelques centaines |
| Marge de setup (ns) | timing__setup__ws | +10,27 | positive |
| Marge de hold (ns) | timing__hold__ws | +0,114 | positive |
| Erreurs DRC Magic | magic__drc_error__count | 0 | 0 |
| Erreurs DRC KLayout | klayout__drc_error__count | 0 | 0 |
| Erreurs LVS | design__lvs_error__count | 0 | 0 |
| f_max estimée | 1 / (20 − ws) | ≈ 103 MHz | au-dessus de 50 MHz |

Les 428 cellules et 3 578 µm² comptent les cellules de remplissage et de découplage ajoutées à la fin du flot (FP_CORE_UTIL = 10 % donne une puce volontairement large). Après le routage, avant le remplissage, le compteur seul faisait 152 cellules pour 778 µm².

### Q20 — Estimer la fréquence maximale
f_max ≈ 1 / (20 − 10,27) ns = 1 / 9,73 ns ≈ **103 MHz**. Ce n'est qu'une estimation : les outils ont choisi et dimensionné les cellules pour tenir 20 ns, pas plus ; les contraintes sur les entrées et sorties sont exprimées en fraction de la période ; et la marge dépend des conditions de fabrication, de tension et de température. La vraie méthode est de relancer le flot avec des périodes de plus en plus courtes jusqu'à une marge proche de 0.
Une marge de hold négative ne se corrige pas en ralentissant l'horloge : le hold compare deux chemins qui partent et arrivent sur le **même** front, la période n'apparaît pas dans la condition. On la corrige en ajoutant du retard (des tampons) sur le chemin trop court, ce que l'outil fait automatiquement.

### Q21 — DRC et LVS
- Le **DRC** vérifie que le dessin respecte les règles de l'usine : largeurs minimales des fils, espacements, recouvrements, densité de métal.
- Le **LVS** extrait le circuit du dessin et vérifie qu'il est identique au circuit voulu : mêmes cellules, mêmes connexions, sans court-circuit ni fil coupé.
- Un GDS avec des erreurs DRC est refusé par l'usine. S'il passait quand même, les puces auraient des courts-circuits ou des fils coupés et ne fonctionneraient pas : des semaines et des milliers d'euros perdus.

### Problèmes rencontrés pendant le flot
- Erreur sg13g2_stdcell : le terminal était revenu sur la technologie IHP par défaut. Correction : sak-pdk sky130A avant de lancer LibreLane (à refaire dans chaque nouveau terminal).
- PermissionError sur un lien symbolique : /foss/designs est un dossier Windows partagé, qui refuse les liens symboliques Linux. Correction : lancer le flot dans une copie du projet dans ~/work, à l'intérieur du conteneur.

## Partie 8 — Makefile, CI et README

### Q22 — Casser le compteur et observer la CI
- Dépôt : https://github.com/Walid110105/rtl-foundations
- J'ai supprimé le retour à 0 du compteur (commit « test: compteur casse volontairement (Q22) ») et poussé.
- GitHub a relancé la CI (`make all`) et le commit a pris une **croix rouge**. Dans l'onglet Actions, job `sim`, étape « Lint et simulations », le journal montre l'erreur du testbench : `Assertion failed … count=10 attendu=0`, suivie de l'arrêt de `make`.
- J'ai annulé le commit avec `git revert` et poussé à nouveau : la coche est redevenue **verte**.
- C'est le rôle de la CI : attraper une régression automatiquement, avant qu'elle n'atteigne le reste de l'équipe.
