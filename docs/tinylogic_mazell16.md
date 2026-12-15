# Tiny Logic — campagne Mazell-16

Jeu de logique numérique : on câble des portes, des bascules puis des blocs de plus en plus gros,
jusqu'à construire un petit ordinateur 16 bits qui exécute un programme.

## Avancement

Campagne terminée : **53 / 53 niveaux**, début décembre 2026.

| Étape de la campagne | Leçon clé |
| --- | --- |
| Portes logiques | ET, OU, NON : toute fonction logique se construit avec elles |
| Multiplexeur | Choisir une entrée parmi deux avec un signal de sélection |
| Bascules et registres | Mémoriser un bit, puis un mot de 8 ou 16 bits, au rythme de l'horloge |
| ALU, RAM | Calculer, puis stocker des données à une adresse |
| Ordinateur 16 bits | Faire travailler tout ça ensemble sous le contrôle d'un programme |

## Deux briques de base

### Le multiplexeur 2 vers 1

![Multiplexeur 2 vers 1](img/tinylogic_mux.png)

`SEL` = 0 : la porte ET du haut laisse passer `A` (grâce au NON) ; `SEL` = 1 : celle du bas laisse passer `B`.
Le OU réunit les deux. En SystemVerilog, tout ce montage s'écrit en une ligne :

```systemverilog
assign out = sel ? b : a;
```

### Le registre 8 bits avec commande d'écriture

![Registre 8 bits](img/tinylogic_register8.png)

Huit bascules D, une par bit. La donnée de 8 bits (`DATA`) est éclatée en bits de poids 1, 2, 4… 128, puis recombinée en sortie.
Devant chaque bascule, un **multiplexeur** choisit :
- `STORE` = 1 : la bascule reçoit le nouveau bit de `DATA` ;
- `STORE` = 0 : elle reçoit sa propre sortie, donc elle garde sa valeur.

C'est la **bascule D avec enable** du cours, faite proprement : aucune porte sur l'horloge, qui arrive directement
sur toutes les bascules. En SystemVerilog :

```systemverilog
always_ff @(posedge clk) if (store) q <= data;
```

## Fiche détaillée : l'ordinateur 16 bits

![Ordinateur 16 bits](img/tinylogic_cpu16.png)

C'est le niveau le plus complexe de la campagne : un vrai petit processeur, qui lit un programme en mémoire,
exécute ses instructions une par une et affiche le résultat sur l'écran.

**Ce que fait le circuit.** À chaque coup d'horloge (`TICK`), il lit l'instruction suivante du programme, l'exécute
(un calcul, une lecture ou une écriture en mémoire, ou un saut), et passe à la suivante. L'interrupteur `RUN` lance
ou arrête l'exécution.

**Comment il est construit.** On retrouve les deux grandes parties de tout processeur :

1. **Le contrôle** (en haut à gauche) :
   - `PC8`, le **compteur de programme** sur 8 bits : il donne l'adresse de l'instruction en cours, et avance d'un pas par cycle ;
   - les **mémoires de programme** (`MEMORY 256×8`), adressées par le PC : l'une contient le code de l'instruction (l'*opcode*),
     une autre sert de **table de décodage** qui transforme ce code en un mot de contrôle de 8 bits, et la troisième
     contient l'**opérande** (une valeur ou une adresse) ;
   - le mot de contrôle est éclaté en 8 signaux (poids 1 à 128) qui pilotent tout le reste : quel multiplexeur choisit quoi,
     quel registre écrit, si la RAM écrit, si on saute.

2. **Le chemin de données** (en bas) :
   - `WIDEN` étend l'opérande de 8 à 16 bits ;
   - un premier `MUX16` choisit l'entrée de l'ALU : l'opérande ou une donnée lue dans la `RAM16` ;
   - `ALU16` fait le calcul ;
   - un second `MUX16` choisit ce qui est rangé dans les registres `REG16` ;
   - un registre sert d'**accumulateur** (il garde le résultat en cours et revient vers l'ALU), l'autre alimente
     l'**écran** (`SCREEN`).

3. **Les sauts** : le bloc `BIT` et les portes `AND` / `OR` testent une condition. Quand elle est vraie, le PC est rechargé
   avec une nouvelle adresse (le fil rouge qui revient vers `PC8`) : c'est ce qui permet les boucles et les `if`.

**Ce que ce niveau m'a appris.**
- Un processeur, c'est un **chemin de données** (registres, ALU, mémoires, multiplexeurs) piloté par un **contrôle**
  (PC + décodage) : exactement la séparation datapath / contrôle du chapitre 8 du cours CNM.
- Le décodeur d'instructions peut être une simple **mémoire** : l'opcode sert d'adresse et le contenu donne les signaux
  de contrôle. C'est la même idée qu'une LUT de FPGA.
- Le programme et les données sont dans des mémoires séparées (architecture de type **Harvard**).

**La difficulté rencontrée.** Le plus dur a été le timing : certains registres se mettaient à jour
au mauvais moment, et les valeurs arrivaient avec un cycle de décalage. Les sauts m'ont aussi posé
problème : le PC avançait parfois alors qu'il devait sauter, ce qui sautait des instructions ou créait
des boucles infinies. Face à un circuit aussi gros qui ne marchait pas, j'ai appris à tester les blocs
un par un (le PC seul, puis le décodage, puis l'ALU) avant de tout relier, et à suivre une instruction
cycle par cycle pour trouver où elle se perdait. C'est la même méthode que pour déboguer du RTL en
simulation : isoler, observer cycle par cycle, corriger.
