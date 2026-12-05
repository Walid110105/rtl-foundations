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