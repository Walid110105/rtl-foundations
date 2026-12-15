# rtl-foundations

Trois blocs SystemVerilog de base, chacun vérifié par un testbench auto-vérifiant, et un premier passage complet
du code RTL au dessin de puce (GDSII) sur la technologie open source SkyWater 130 nm.

> **Projet personnel d'apprentissage** (décembre 2026). Les commentaires du code sont volontairement détaillés
> et en français : ce sont mes notes de cours.

## Les blocs

| Bloc | Rôle | Paramètres | Statut |
| --- | --- | --- | --- |
| [`counter_param`](rtl/counter_param.sv) | Compteur modulo (MAX+1) avec impulsion `tick` | `WIDTH`, `MAX` | PASS (52 cycles vérifiés) + GDS (DRC 0, LVS 0) |
| [`shift_reg`](rtl/shift_reg.sv) | Registre à décalage gauche/droite, chargement parallèle (PISO / SIPO) | `WIDTH` | PASS (236 cycles vérifiés) |
| [`debounce_fsm`](rtl/debounce_fsm.sv) | Anti-rebond : synchroniseur 2 bascules + machine de Moore + temporisateur | `N_CYC` (10 ms à 50 MHz) | PASS (rebonds aléatoires) |

Chaque testbench (dossier [`tb/`](tb)) compare le bloc à un modèle de référence, à chaque cycle,
et n'affiche `PASS` que si aucune erreur n'a été détectée.

## Rejouer les simulations

Dans le conteneur [IIC-OSIC-TOOLS](https://github.com/iic-jku/IIC-OSIC-TOOLS), depuis la racine du dépôt :

```bash
verilator --binary --timing --trace-fst -Irtl tb/tb_counter_param.sv rtl/counter_param.sv --top-module tb_counter_param -o sim_counter
./obj_dir/sim_counter
```

Même principe pour `tb_shift_reg` et `tb_debounce_fsm`.

## Chronogramme du compteur

![Chronogramme du compteur](docs/img/counter.png)

Simulation Verilator, de 0 à 550 ns (WIDTH = 4, MAX = 9), vue dans GTKWave. `count` n'avance que sur les fronts montants où `en` = 1, et se fige quand `en` = 0. `tick` vaut 1 quand `count` = 9 **et** `en` = 1 : `count` passe à 9 à 310 ns ; à 320 ns, `en` retombe, donc le compteur reste à 9 et `tick` retombe ; à 340 ns, `en` revient à 1, `tick` remonte, et `count` repart à 0 au front suivant (350 ns).

## Du code au silicium (SKY130, LibreLane)

![Layout du compteur](docs/img/layout.png)

Le compteur 8 bits, placé et routé par LibreLane, vu dans KLayout. Horloge visée : 50 MHz (20 ns).

| Cellules | Surface (µm²) | Marge de setup | Marge de hold | f_max estimée | DRC | LVS |
| --- | --- | --- | --- | --- | --- | --- |
| 428 (dont 152 avant remplissage) | 3 578 (778 avant remplissage) | +10,27 ns | +0,11 ns | ≈ 103 MHz | 0 | 0 |

Configuration : [`openlane/counter_param/config.json`](openlane/counter_param/config.json).

## Avant le RTL : les bases, à la main

- [NandGame](docs/nandgame_progress.md) : de la porte NAND à la bascule D maître-esclave.
- [Tiny Logic](docs/tinylogic_mazell16.md) : jusqu'à un petit ordinateur 16 bits (PC, décodeur, ALU, RAM).
- [Compte rendu](docs/compte_rendu.md) : mes réponses aux questions du parcours.

## Outils

| Outil | Version |
| --- | --- |
| Verilator | 5.054 |
| Yosys | 0.71 |
| GTKWave | 4.0.0-prealpha |
| Magic | 8.3.706 |
| KLayout | 0.30.14 |
| LibreLane | IIC-OSIC-TOOLS, décembre 2026 |
| PDK | sky130A (`sky130_fd_sc_hd`) |
| Environnement | Docker `hpretl/iic-osic-tools:latest` |

## Ce que je dois retenir de ce projet

*Note pour moi, à relire avant un entretien ou avant de reprendre le projet.*

**Le langage**
- `always_ff @(posedge clk)` avec `<=` construit des **bascules** ; `assign` ou `always_comb` avec `=` construit de la **logique** (des fils et des portes). `logic` ne décide rien : c'est le bloc qui décide.
- Un signal = une seule affectation. Deux `assign` sur le même fil, c'est un court-circuit.
- Les largeurs comptent : `8'd5`, `'0`, `WIDTH'(MAX)`. Un avertissement de troncature cache presque toujours un bug.
- `{a, b}` colle des bits : `{sr_q[6:0], ser_in}` est un décalage.
- `|` (bit à bit, garde la largeur) et `||` (logique, rend 1 bit) ne sont pas la même chose.

**La conception**
- Un circuit synchrone n'avance que d'un pas par front d'horloge. Raisonner cycle par cycle.
- Tout signal venu de l'extérieur passe par un **synchroniseur à 2 bascules**, sans porte entre les deux (métastabilité).
- Machine de **Moore** : les sorties ne dépendent que de l'état, donc elles sortent de bascules, sans parasite.
- Dans un `always_comb`, toujours une **valeur par défaut** en tête : sinon l'outil crée un latch.
- Pas de logique sur l'horloge : pour un enable, un multiplexeur devant la bascule.

**La vérification**
- Un testbench auto-vérifiant compare le circuit à un modèle de référence à chaque cycle et dit PASS ou FAIL tout seul.
- Un bon vecteur de test doit pouvoir faire échouer le circuit (A5 est un palindrome binaire : il ne voit pas une inversion de l'ordre des bits, B4 si).

**Du RTL au silicium**
- Le flot : synthèse (code → portes) → placement → arbre d'horloge → routage → vérifications.
- **Marge de setup positive** = la puce tient la fréquence visée ; f_max ≈ 1 / (période − marge).
- Le **hold** ne se corrige pas en ralentissant l'horloge (même front), mais en ajoutant du retard.
- **DRC** = respect des règles de l'usine ; **LVS** = le dessin correspond bien au circuit. Les deux à 0 avant tout envoi.

**Les pièges d'environnement rencontrés**
- Dans le conteneur, chaque nouveau terminal repart sur la technologie IHP : taper `sak-pdk sky130A`.
- LibreLane ne marche pas dans le dossier partagé avec Windows (liens symboliques refusés) : lancer le flot dans `~/work`.
