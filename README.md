# Multiplication matricielle par réseau systolique

**Université d'Antananarivo - M I T** 

#Auteurs : **RAMANAVAHY ANDRIANJAFY Miaritiana Emile** & **PABLO Y IARIVO Hendrinimerina**

**Conception en Verilog, simulation et implémentation sur FPGA**

*Présentation d'examen final*

---

## Plan du document

| N° | Chapitre | Page |
|----|----------|------|
| | Introduction | 1 |
| 1 | Les réseaux systolique | 1 |
| 2 | Les briques de base en Verilog structurel | 3 |
| 3 | Le MAC : multiplication et accumulation | 6 |
| 4 | Le Processing Element en Verilog | 9 |
| 5 | Simulation d'un réseau systolique 4 × 4 avec Icarus Verilog | 10 |
| 6 | Programmation du réseau systolique sur FPGA | 14 |
| | Conclusion | 16 |

---

## Introduction

La multiplication matricielle est l'une des opérations fondamentales des mathématiques, de l'informatique et du calcul moderne. Même si elle paraît simple au premier abord, elle joue un rôle crucial dans de nombreuses technologies actuelles, en particulier l'intelligence artificielle (IA), l'apprentissage automatique (Machine Learning) et l'apprentissage profond (Deep Learning).

En informatique classique, elle sert au calcul scientifique, à l'infographie, au traitement d'images et aux simulations numériques. Avec l'évolution rapide de l'intelligence artificielle, son importance a considérablement augmenté.

Ce document présente une façon d'accélérer cette opération avec un matériel dédié : un **réseau systolique**. Nous commençons par en expliquer le principe (chapitre 1), puis nous construisons ses composants en Verilog structurel : additionneur, multiplieur (chapitre 2), unité de multiplication-accumulation (chapitre 3) et cellule de calcul (chapitre 4). Nous simulons ensuite un réseau 4 × 4 avec Icarus Verilog (chapitre 5), avant de l'implanter sur un FPGA Cyclone II commandé depuis un programme C++ (chapitre 6).

---

## Chapitre 1 : Les réseaux systolique

### 1.1 Principe général

Un réseau systolique (*systolic array*) est une architecture matérielle implantée sur une puce afin de multiplier deux matrices. Introduisons son principe avec un exemple simple.

Soient A et B deux matrices de taille 2 × 2, d'éléments généraux $a_{ij}$ et $b_{ij}$ :

$$
A = \begin{pmatrix} a_{11} & a_{12} \\ a_{21} & a_{22} \end{pmatrix},\quad
B = \begin{pmatrix} b_{11} & b_{12} \\ b_{21} & b_{22} \end{pmatrix}.
$$

La matrice résultat est $C = A \times B$ :

$$
C = \begin{pmatrix} c_{11} & c_{12} \\ c_{21} & c_{22} \end{pmatrix}
= \begin{pmatrix}
a_{11}b_{11} + a_{12}b_{21} & a_{11}b_{12} + a_{12}b_{22} \\
a_{21}b_{11} + a_{22}b_{21} & a_{21}b_{12} + a_{22}b_{22}
\end{pmatrix}
$$

L'idée principale d'un réseau systolique est de **synchroniser l'injection des données de A et de B** afin de calculer tous les éléments de C en parallèle, chacun étant calculé par une cellule de calcul dédiée.

### 1.2 Le Processing Element (PE)

Le réseau est une grille de cellules identiques. Chaque nœud circulaire de la figure est un **Processing Element (PE)**, qui contient des registres locaux et une unité de multiplication-accumulation (*Multiply-Accumulate*, MAC).

```
                colonne 1 de B   colonne 2 de B
                      b                b
                      ↓                ↓
ligne 1 de A  a → [ PE1,1 ] ──a──→ [ PE1,2 ]
                   (c11)    │         (c12)
                            b          b
                            ↓          ↓
ligne 2 de A  a → [ PE2,1 ] ──a──→ [ PE2,2 ]
                   (c21)              (c22)
```

Le fonctionnement d'un PE est le suivant :

- **Entrées** : il reçoit une valeur `a` par la gauche (ligne de A) et une valeur `b` par le haut (colonne de B).
- **Opération** : il calcule
  `Accumulateur ← Accumulateur + (a × b)`.
- **Routage** : au cycle d'horloge suivant, il transmet `a` vers la droite, au PE voisin, et `b` vers le bas, au PE situé en dessous.
- **Sortie** : à la fin de l'exécution, l'accumulateur interne de $PE_{i,j}$ contient l'élément $c_{i,j}$.

### 1.3 L'algorithme d'accumulation

Dans un réseau systolique pour la multiplication matricielle, l'« algorithme d'accumulation » désigne la manière dont les sommes partielles du produit scalaire sont rassemblées dans le temps et dans l'espace. Deux paradigmes permettent d'accumuler sans accès à une mémoire de type processeur :

- le **résultat stationnaire** (*Stationary Result* ou *Output-Stationary*) : l'accumulation se fait à l'intérieur des PE ;
- le **résultat mobile** (*Moving Result*) : l'accumulation se fait le long du flux de données.

Notre réseau utilise l'algorithme à **résultat stationnaire**. Les éléments de la matrice C ne se déplacent jamais : chaque PE est chargé de calculer et de conserver un seul élément du résultat.

- $PE_{1,1}$ accumule $c_{11}$ ;
- $PE_{1,2}$ accumule $c_{12}$ ;
- $PE_{2,1}$ accumule $c_{21}$ ;
- $PE_{2,2}$ accumule $c_{22}$.

**L'état local :**

Chaque PE contient un registre dédié, appelé accumulateur (R) :

$$
R_{i,j}^{(t)} = R_{i,j}^{(t-1)} + (a_{in} \times b_{in}).
$$

- Avant le début du calcul, tous les registres $R_{i,j}$ sont remis à 0.
- Pendant le calcul, les produits partiels sont ajoutés de façon répétée à $R_{i,j}$.
- Après N additions de produits (N étant la dimension intérieure des matrices, ici N = 2), l'accumulation est terminée : $R_{i,j} = c_{i,j}$.

### 1.4 Déroulement du calcul

Les lignes de A entrent par la gauche et les colonnes de B par le haut, avec un décalage d'un cycle par ligne et par colonne. Ainsi, $a_{ik}$ et $b_{kj}$ arrivent ensemble dans $PE_{i,j}$ au cycle $i + j + k - 2$. Pour notre exemple 2 × 2 :

| Cycle | PE1,1 | PE1,2 | PE2,1 | PE2,2 |
|:-----:|:-----:|:-----:|:-----:|:-----:|
| 1 | a11·b11 | – | – | – |
| 2 | a12·b21 | a11·b12 | a21·b11 | – |
| 3 | – | a12·b22 | a22·b21 | a21·b12 |
| 4 | – | – | – | a22·b22 |

Chaque PE effectue bien ses deux multiplications-accumulations et obtient son élément de C (par exemple $c_{11} = a_{11}b_{11} + a_{12}b_{21}$). Pour deux matrices N × N, le calcul complet dure **3N − 2 cycles** : 4 cycles pour N = 2 et 10 cycles pour N = 4.

---

## Chapitre 2 : Les briques de base en Verilog structurel

### 2.1 Le Verilog structurel

Le Verilog structurel est un langage qui permet de générer des portes logiques à partir de code. Il est généralement utilisé pour créer des fonctions de base comme l'addition (`full_adder`) et la multiplication sur 4 bits, qui serviront à exécuter l'algorithme du réseau systolique.

### 2.2 L'additionneur complet (`full_adder`)

Pour l'addition, prenons l'exemple de l'addition en binaire (base 2). Pour une addition sur 1 bit, on a :

| a | b | résultat | retenue |
|:-:|:-:|:--------:|:-------:|
| 0 | 1 | 1 | 0 |
| 1 | 0 | 1 | 0 |
| 0 | 0 | 0 | 0 |
| 1 | 1 | 0 | 1 |

Mais dans ce cas, il faut aussi un nombre externe, appelé `c_in` (retenue entrante) : on calcule alors $a + b + c_{in}$, et la sortie est `xor(a, b, cin)`.

Pour la retenue, on utilise le circuit suivant :

```
a ──┬──[XOR]── s1 ──┬──[XOR]── sum
b ──┘               │
                    └──[AND]── c2 ──┐
cin ────────────────┘               ├──[OR]── cout
a, b ───────────────[AND]── c1 ─────┘
```

Les signaux intermédiaires sont $s1 = a \oplus b$, $c1 = a \cdot b$ et $c2 = c_{in} \cdot s1$, d'où $sum = s1 \oplus c_{in}$ et $c_{out} = c1 + c2$.

| a | b | c_in | s1 | c1 | c2 | sum | c_out |
|:-:|:-:|:----:|:--:|:--:|:--:|:---:|:-----:|
| 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| 0 | 0 | 1 | 0 | 0 | 0 | 1 | 0 |
| 0 | 1 | 0 | 1 | 0 | 0 | 1 | 0 |
| 0 | 1 | 1 | 1 | 0 | 1 | 0 | 1 |
| 1 | 0 | 0 | 1 | 0 | 0 | 1 | 0 |
| 1 | 0 | 1 | 1 | 0 | 1 | 0 | 1 |
| 1 | 1 | 0 | 0 | 1 | 0 | 0 | 1 |
| 1 | 1 | 1 | 0 | 1 | 0 | 1 | 1 |

Le code Verilog :

```verilog
module fullad(sum,c_out,a,b,c_in);
input a,b,c_in;
output sum,c_out;
wire s1,c1,c2;
xor(s1,a,b);
xor(sum,s1,c_in);
and(c2,c_in,s1);
and(c1,a,b);
or(c_out,c2,c1);
endmodule
```

### 2.3 L'additionneur 8 bits

Pour l'addition sur 8 bits, on réutilise uniquement ce module, bit par bit, en chaînant les retenues d'un bit au suivant (additionneur à propagation de retenue) :

```verilog
module fulladder8(
input [7:0] A,
input [7:0] B,
input C_in,
output [7:0] Sum,
output C_out
);
wire [6:0] c;
fullad FA0(Sum[0], c[0], A[0], B[0], C_in);
fullad FA1(Sum[1], c[1], A[1], B[1], c[0]);
fullad FA2(Sum[2], c[2], A[2], B[2], c[1]);
fullad FA3(Sum[3], c[3], A[3], B[3], c[2]);
fullad FA4(Sum[4], c[4], A[4], B[4], c[3]);
fullad FA5(Sum[5], c[5], A[5], B[5], c[4]);
fullad FA6(Sum[6], c[6], A[6], B[6], c[5]);
fullad FA7(Sum[7], C_out, A[7], B[7], c[6]);
endmodule
```

### 2.4 La multiplication sur 4 bits

Pour la multiplication sur 1 bit, on utilise seulement la porte AND, mais le problème est que la multiplication en binaire n'est pas aussi simple que cela. Par exemple, calculons $6 \times 7 = 42$ :

$$6 = 0 \times 2^3 + 1 \times 2^2 + 1 \times 2^1 + 0 \times 2^0,\qquad 7 = 0 \times 2^3 + 1 \times 2^2 + 1 \times 2^1 + 1 \times 2^0,$$

donc

$$6 \times 7 = (0 \times 2^3 + 1 \times 2^2 + 1 \times 2^1 + 0 \times 2^0)(0 \times 2^3 + 1 \times 2^2 + 1 \times 2^1 + 1 \times 2^0).$$

On voit que si $A = A_3A_2A_1A_0$ et $B = B_3B_2B_1B_0$, on obtient un nombre sur 8 bits, $P = P_7P_6P_5P_4P_3P_2P_1P_0$, qui se calcule de la façon suivante.

**Les produits partiels :**

Chaque bit $B_j$ de B multiplie tout le nombre A (par de simples portes AND : $A_i \cdot B_j$), puis le résultat est décalé de $j$ rangs vers la gauche :

$$P = A \times B = A \times B_0 \times 2^0 + A \times B_1 \times 2^1 + A \times B_2 \times 2^2 + A \times B_3 \times 2^3 = \sum_{i=0}^{3}\sum_{j=0}^{3} A_i B_j\, 2^{i+j}.$$

| | 2⁷ | 2⁶ | 2⁵ | 2⁴ | 2³ | 2² | 2¹ | 2⁰ |
|---|:-:|:-:|:-:|:-:|:-:|:-:|:-:|:-:|
| A × B0 | | | | | A3B0 | A2B0 | A1B0 | A0B0 |
| A × B1 × 2 | | | | A3B1 | A2B1 | A1B1 | A0B1 | |
| A × B2 × 4 | | | A3B2 | A2B2 | A1B2 | A0B2 | | |
| A × B3 × 8 | | A3B3 | A2B3 | A1B3 | A0B3 | | | |
| **P** | P7 | P6 | P5 | P4 | P3 | P2 | P1 | P0 |

**Application à 6 × 7 :**

Ici A = 0110 et B = 0111, donc $B_0 = B_1 = B_2 = 1$ et $B_3 = 0$. Les quatre produits partiels sont :

| | 2⁷ | 2⁶ | 2⁵ | 2⁴ | 2³ | 2² | 2¹ | 2⁰ | valeur |
|---|:-:|:-:|:-:|:-:|:-:|:-:|:-:|:-:|:-:|
| A × B0 | 0 | 0 | 0 | 0 | 0 | 1 | 1 | 0 | 6 |
| A × B1 × 2 | 0 | 0 | 0 | 0 | 1 | 1 | 0 | 0 | 12 |
| A × B2 × 4 | 0 | 0 | 0 | 1 | 1 | 0 | 0 | 0 | 24 |
| A × B3 × 8 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| **P** | 0 | 0 | 1 | 0 | 1 | 0 | 1 | 0 | **42** |

**La somme :**

On additionne les produits partiels colonne par colonne, en propageant les retenues (c'est exactement le rôle du `full_adder`) :

| Rang k | 7 | 6 | 5 | 4 | 3 | 2 | 1 | 0 |
|---|:-:|:-:|:-:|:-:|:-:|:-:|:-:|:-:|
| Somme des bits de la colonne | 0 | 0 | 0 | 1 | 2 | 2 | 1 | 0 |
| Retenue entrante | 0 | 0 | 1 | 1 | 1 | 0 | 0 | 0 |
| Total | 0 | 0 | 1 | 2 | 3 | 2 | 1 | 0 |
| Bit $P_k$ (total modulo 2) | 0 | 0 | 1 | 0 | 1 | 0 | 1 | 0 |
| Retenue sortante (total div. 2) | 0 | 0 | 0 | 1 | 1 | 1 | 0 | 0 |

Donc $P = 00101010_2 = 2^5 + 2^3 + 2^1 = 32 + 8 + 2 = 42 = 6 \times 7$.

Avec le module `fulladder8`, on additionne les produits partiels deux par deux :

- `00000110 + 00001100 = 00010010` (6 + 12 = 18),
- `00010010 + 00011000 = 00101010` (18 + 24 = 42),
- `00101010 + 00000000 = 00101010` (42 + 0 = 42).

**Bilan pour un multiplieur 4 bits**

- 16 portes AND (une pour chaque produit $A_i \cdot B_j$) ;
- 3 additionneurs 8 bits `fulladder8` en cascade pour additionner les 4 produits partiels ;
- le résultat tient toujours sur 8 bits, car 15 × 15 = 225 < 256.

---

## Chapitre 3 : Le MAC : multiplication et accumulation

### 3.1 Définition

Un **MAC** (*Multiply-Accumulate*) est un composant arithmétique fondamental des circuits numériques, notamment dans :

- l'intelligence artificielle et les réseaux de neurones ;
- le traitement numérique du signal (DSP) ;
- la multiplication matricielle ;
- les réseaux systoliques ;
- les opérations de convolution.

Son rôle est d'effectuer une multiplication et d'accumuler le résultat dans une valeur existante. L'opération mathématique est :

$$C_{new} = C_{old} + (A \times B)$$

où A est la première entrée, B la seconde entrée, $C_{old}$ la valeur accumulée précédente et $C_{new}$ la nouvelle valeur accumulée.

**Exemple :**

Supposons A = 3, B = 4 et $C_{old}$ = 5. Le MAC calcule

$$C_{new} = 5 + (3 \times 4) = 17.$$

Au cycle d'horloge suivant, si A = 2 et B = 6 :

$$C_{new} = 17 + (2 \times 6) = 29.$$

L'accumulateur conserve le résultat précédent et lui ajoute le nouveau produit.

### 3.2 Le module Verilog

```verilog
module mac(
input clk,
input reset,
input [3:0] a,
input [3:0] b,
output reg [11:0] c
);
wire [7:0] product;
wire mult_cout;
wire [11:0] extended_product;
wire [11:0] sum;
wire add_cout;

// Multiplication
multiplier4 mult(a, b, product, mult_cout);

// Extend to 12 bits
assign extended_product = {3'b000, mult_cout, product};

// 12-bit addition
fulladder12 adder(extended_product,c, 1'b0,sum,add_cout);

// Accumulator
always @(posedge clk or posedge reset) begin
if (reset)
c <= 12'b0;
else
c <= sum;
end
endmodule
```

Ce module utilise deux sous-modules définis à part : `multiplier4(a, b, product, mult_cout)`, le multiplieur 4 bits du chapitre 2, et `fulladder12(A, B, C_in, Sum, C_out)`, l'additionneur 12 bits construit comme `fulladder8`, mais avec 12 `fullad` chaînés.

### 3.3 Principe de fonctionnement

1. `multiplier4` calcule a × b (circuit combinatoire, sans horloge).
2. Le produit est étendu de 8 à 12 bits (`extended_product`).
3. `fulladder12` additionne ce produit à la valeur actuelle de `c` : `sum = extended_product + c` (le `C_in` est fixé à `1'b0`).
4. Au front montant de `clk`, le registre `c` mémorise `sum`. La sortie `c` est renvoyée à l'entrée de l'additionneur : cette boucle de rétroaction est l'**accumulateur**.
5. Le signal `reset` (asynchrone, car `posedge reset` figure dans la liste de sensibilité) remet `c` à 0 : on le déclenche avant chaque nouveau coefficient à calculer.

Si $c^{(0)} = 0$, alors après $n$ fronts d'horloge : $c^{(n)} = \sum_{t=1}^{n} a^{(t)} b^{(t)}$, c'est-à-dire un produit scalaire.

**Analyse du bloc `always` :**

- `always @(posedge clk or posedge reset)` : le bloc s'exécute lorsque l'horloge passe de 0 à 1, ou lorsque `reset` passe de 0 à 1.
- `if (reset) c <= 12'b0;` : l'accumulateur est remis à zéro.
- `else c <= sum;` : la nouvelle somme est mémorisée dans le registre `c`.

L'opérateur `<=` est une **affectation non bloquante**. Elle est couramment utilisée pour la logique séquentielle : toutes les affectations d'un même front d'horloge sont évaluées, puis appliquées simultanément, comme le feraient des bascules D.

Le registre `c` est décrit en style comportemental (`always`, d'où `output reg`), alors que le multiplieur et l'additionneur sont décrits en style structurel.

### 3.4 Pourquoi 12 bits et non 4 bits ?

Les entrées `a` et `b` ont 4 bits (valeurs de 0 à 15), mais la sortie `c` doit pouvoir contenir une somme de produits :

- Un seul produit peut valoir jusqu'à 15 × 15 = 225, donc il lui faut déjà 8 bits : 4 bits ne suffiraient pas, ils s'arrêtent à 15.
- Plusieurs produits s'additionnent dans `c` : avec 8 bits (maximum 255), deux produits suffisent à déborder (225 + 225 = 450 > 255).
- Additionner N produits de 225 au plus demande $\lceil \log_2(225N + 1) \rceil$ bits :

| Nombre de produits N | 1 | 2 | 4 | 8 | 16 | 18 | 19 |
|---|:-:|:-:|:-:|:-:|:-:|:-:|:-:|
| Valeur maximale | 225 | 450 | 900 | 1800 | 3600 | 4050 | 4275 |
| Bits nécessaires | 8 | 9 | 10 | 11 | 12 | 12 | 13 |

Avec 12 bits, `c` peut contenir jusqu'à $2^{12} - 1 = 4095$ : on peut accumuler sans risque jusqu'à 18 produits. La règle générale est qu'additionner $2^k$ nombres de 8 bits demande $8 + k$ bits ; avec $k = 4$, on obtient bien 12 bits pour 16 produits. Pour des matrices $n \times n$ à coefficients de 4 bits, chaque coefficient du produit est une somme de $n$ produits, donc 12 bits conviennent jusqu'à $n = 18$ (pour $n = 4$, 900 tient déjà sur 10 bits).

**Dépassement.** La retenue `add_cout` n'est pas utilisée : si `c` dépasse 4095, il repart de 0 sans avertissement. Elle pourrait servir de signal de dépassement.

### 3.5 L'extension de 8 à 12 bits

L'additionneur `fulladder12` attend deux opérandes de 12 bits, alors que le multiplieur fournit un produit de 8 bits (plus la retenue `mult_cout`). On complète donc le produit à gauche, côté poids forts, avec des zéros :

```verilog
assign extended_product = {3'b000, mult_cout, product};
```

| Bits | 11 | 10 | 9 | 8 | 7 à 0 |
|---|:-:|:-:|:-:|:-:|:-:|
| Contenu | 0 | 0 | 0 | mult_cout | product[7:0] |
| Poids | 2¹¹ | 2¹⁰ | 2⁹ | 2⁸ | 2⁷ à 2⁰ |

- Les accolades `{ ... }` concatènent les signaux : 3 + 1 + 8 = 12 bits.
- Les zéros ajoutés à gauche ne changent pas la valeur du nombre. Par exemple, pour 6 × 7 : `product = 00101010` et l'extension donne `000000101010`, soit toujours 42.
- Les nombres sont non signés, on complète donc par des zéros (*extension par zéros*). Pour des nombres signés en complément à deux, il faudrait recopier le bit de signe (*extension de signe*).
- `mult_cout` est la retenue du multiplieur. Comme 15 × 15 = 225 < 256, elle vaut toujours 0 si le multiplieur est correct ; on la garde en bit 8 pour ne perdre aucune information.

---

## Chapitre 4 : Le Processing Element en Verilog

### 4.1 Le module PE

Le PE du chapitre 1 est la réunion d'un MAC et de deux registres qui retransmettent les données `a` et `b` aux PE voisins :

```verilog
module PE(
input clk,
input reset,
input [3:0] a_in,
input [3:0] b_in,
output reg [3:0] a_out,
output reg [3:0] b_out,
output [11:0] c
);
always @(posedge clk or posedge reset) begin
if (reset) begin
a_out <= 0;
b_out <= 0;
end
else begin
a_out <= a_in;
b_out <= b_in;
end
end
mac MAC1(.clk(clk),.reset(reset),.a(a_in),.b(b_in),.c(c));
endmodule
```

Le MAC reçoit directement `a_in` et `b_in`, tandis que `a_out` et `b_out` transmettent ces mêmes valeurs aux voisins avec un cycle de retard.

### 4.2 Les signaux du PE

| Signal | Direction | Largeur | Rôle |
|---|---|:-:|---|
| `clk` | Entrée | 1 | Synchronise les opérations |
| `reset` | Entrée | 1 | Réinitialise le PE |
| `a_in` | Entrée | 4 | Reçoit les données de la matrice A |
| `b_in` | Entrée | 4 | Reçoit les données de la matrice B |
| `a_out` | Sortie | 4 | Transmet A horizontalement |
| `b_out` | Sortie | 4 | Transmet B verticalement |
| `c` | Sortie | 12 | Résultat accumulé |

Il faut bien distinguer `a_in` et `a_out` :

- `a_in` : les données qui **entrent** dans le PE ;
- `a_out` : les données qui **sortent** du PE.

Le même principe s'applique à B.

### 4.3 Les registres de transmission

Le bloc suivant réalise deux registres :

```verilog
always @(posedge clk or posedge reset) begin
if (reset) begin
a_out <= 0;
b_out <= 0;
end
else begin
a_out <= a_in;
b_out <= b_in;
end
end
```

**Premier cas : le reset :**

Lorsque `reset` devient actif, les deux registres de sortie sont remis à zéro :

```verilog
if (reset) begin
a_out <= 0;
b_out <= 0;
end
```

**Second cas : la transmission des données :**

À chaque front montant de l'horloge :

```verilog
else begin
a_out <= a_in;
b_out <= b_in;
end
```

$$a_{out}(t+1) = a_{in}(t),\qquad b_{out}(t+1) = b_{in}(t).$$

Le PE reçoit donc les données et les retransmet un cycle d'horloge plus tard.

### 4.4 Pourquoi utiliser des registres ?

Un réseau systolique repose sur un déplacement synchronisé des données. Chaque PE traite les données à des cycles d'horloge précis, ce qui permet aux données de se propager dans le réseau de façon organisée : c'est ce retard d'un cycle par PE qui produit le décalage en diagonale décrit à la section 1.4.

---

## Chapitre 5 : Simulation d'un réseau systolique 4 × 4 avec Icarus Verilog

Le module `systolic` est l'environnement de simulation de plus haut niveau (*top-level*). Son rôle est de charger les deux matrices d'entrée, de générer l'horloge, d'organiser l'injection des données, de connecter les processing elements et d'afficher le résultat final. Examinons ses principaux composants.

### 5.1 Déclaration des variables de simulation

```verilog
reg [3:0] A [0:15];
reg [3:0] B [0:15];
wire [11:0] C [0:3][0:3];
wire [3:0] a_bus [0:3][0:4];
wire [3:0] b_bus [0:4][0:3];
wire [3:0] a_forward [0:3][0:3];
wire [3:0] b_forward [0:3][0:3];
```

Ces déclarations représentent les structures de données utilisées dans toute la simulation :

- `A` et `B` stockent les deux matrices d'entrée sous forme de tableaux à une dimension de 16 éléments ;
- `C` représente la matrice résultat 4 × 4 ;
- `a_bus` et `b_bus` représentent les chemins de communication horizontaux et verticaux ;
- `a_forward` et `b_forward` contiennent les signaux de transmission entre les processing elements.

Les matrices d'entrée utilisent une indexation par lignes :

$$A[i, j] \rightarrow A[4i + j].$$

### 5.2 Génération de l'horloge

```verilog
initial begin
clk = 0;
forever #5 clk = ~clk;
end
```

Ce bloc génère l'horloge de la simulation. Elle change d'état toutes les cinq unités de temps, ce qui donne une période de dix unités. L'horloge synchronise toutes les opérations séquentielles du réseau systolique.

### 5.3 Chargement des matrices depuis un fichier

```verilog
file = $fopen("data.txt", "r");
```

La simulation lit les matrices d'entrée dans un fichier externe. La première boucle charge la matrice A :

```verilog
for (i = 0; i < 16; i = i + 1) begin
status = $fscanf(file, "%b", value);
A[i] = value;
end
```

La seconde boucle fait la même chose pour la matrice B. Le format `%b` indique que les valeurs sont lues en binaire. Après le chargement des deux matrices, le fichier est fermé avec `$fclose(file)`. Cette approche permet de changer les matrices d'entrée sans modifier le code source Verilog.

### 5.4 Reset et contrôle de la simulation

```verilog
#10 reset = 0;
wait(done == 1);
```

Le reset est d'abord activé pour initialiser le système, puis relâché au bout de dix unités de temps de simulation. L'instruction `wait` suspend l'exécution du bloc `initial` jusqu'à ce que `done` passe à 1. Le contrôleur de cycles est chargé de produire ce signal de fin :

```verilog
always @(posedge clk or posedge reset) begin
if (reset) begin
cycle_count <= 0;
done <= 0;
end
else if (!done) begin
if (cycle_count == 12)
done <= 1;
else
cycle_count <= cycle_count + 1'b1;
end
end
```

À chaque front montant de l'horloge, le compteur s'incrémente jusqu'à atteindre 12 ; à ce moment, `done` passe à 1. Cela fournit une durée de simulation fixe.

**Pourquoi 12 cycles ?** Dans un réseau N × N, le dernier PE reçoit son dernier couple d'opérandes après 3N − 2 cycles, soit 10 cycles pour N = 4. Le compteur arrêté à 12 laisse donc une marge de sécurité.

### 5.5 Injection décalée des entrées (*skewing*)

L'injection décalée organise les instants d'arrivée des éléments des matrices. La matrice A entre par la gauche, tandis que la matrice B entre par le haut.

**Matrice A :**

```verilog
for (r = 0; r < 4; r = r + 1) begin
assign a_bus[r][0] =
(cycle_count >= r && cycle_count < r+4)
? A[r*4 + cycle_count-r]
: 4'b0000;
end
```

Chaque ligne commence à recevoir ses éléments à un cycle différent :

- la ligne 0 commence au cycle 0 ;
- la ligne 1 commence au cycle 1 ;
- la ligne 2 commence au cycle 2 ;
- la ligne 3 commence au cycle 3.

Cela crée un motif d'injection en diagonale.

**Matrice B :**

```verilog
for (col = 0; col < 4; col = col + 1) begin
assign b_bus[0][col] =
(cycle_count >= col && cycle_count < col+4)
? B[(cycle_count-col)*4 + col]
: 4'b0000;
end
```

Le même principe s'applique à la matrice B, mais l'injection est organisée par colonnes : chaque colonne commence un cycle après la précédente.

Cette synchronisation garantit que les éléments correspondants de A et de B arrivent en même temps dans les processing elements appropriés.

### 5.6 Génération de l'architecture 4 × 4

```verilog
generate
for (r = 0; r < 4; r = r + 1) begin : PE_ROW
for (col = 0; col < 4; col = col + 1) begin : PE_COL
```

Ces boucles `generate` imbriquées créent automatiquement les 16 processing elements. Au lieu d'instancier chaque élément à la main, Verilog génère quatre lignes de quatre PE. Chaque instance reçoit les signaux d'entrée correspondant à sa position :

```verilog
PE PE_UNIT (
.clk(clk),
.reset(reset),
.a_in(a_bus[r][col]),
.b_in(b_bus[r][col]),
.a_out(a_forward[r][col]),
.b_out(b_forward[r][col]),
.c(C[r][col])
);
```

**Transmission horizontale :**

```verilog
assign a_bus[r][col+1] =
a_forward[r][col];
```

La sortie horizontale d'un processing element devient l'entrée de son voisin de droite.

**Transmission verticale :**

```verilog
assign b_bus[r+1][col] =
b_forward[r][col];
```

De même, la sortie verticale devient l'entrée du processing element situé en dessous. Ces connexions établissent le réseau de communication de l'architecture 4 × 4.

### 5.7 Affichage du résultat

Lorsque `done` passe à 1, la simulation affiche la matrice résultat :

```verilog
$display("\nRESULT MATRIX C:");
for (i = 0; i < 4; i = i + 1) begin
for (j = 0; j < 4; j = j + 1) begin
$write("%5d ", C[i][j]);
end
$display("");
end
$finish;
```

Les boucles imbriquées parcourent la matrice résultat ligne par ligne. `$write` affiche chaque élément, tandis que `$display` passe à la ligne après chaque ligne de la matrice. Enfin, `$finish` termine la simulation.

### 5.8 Déroulement général de la simulation

1. Charger A et B depuis `data.txt`.
2. Initialiser l'horloge et le reset.
3. Décaler et injecter les éléments des matrices.
4. Connecter les 16 processing elements.
5. Surveiller les cycles d'horloge jusqu'à `done`.
6. Afficher la matrice C et terminer.

**En résumé.** Ce module coordonne toute la simulation : lecture de fichier, génération de l'horloge, synchronisation des entrées, instanciation du matériel, connexions de communication et affichage du résultat. Il permet de vérifier le comportement de l'architecture systolique 4 × 4 avec Icarus Verilog avant de passer à l'implémentation physique sur FPGA.

---

## Chapitre 6 : Programmation du réseau systolique sur FPGA

Une fois le réseau systolique conçu et simulé en Verilog, l'étape suivante est de l'implémenter sur un vrai FPGA, dans notre cas le **Cyclone II EP2C5T144C8N**. L'objectif est d'envoyer deux matrices depuis un ordinateur, d'effectuer la multiplication à l'intérieur du FPGA, puis de récupérer la matrice résultat.

### 6.1 Architecture de communication

Nous utilisons la chaîne de communication suivante :

```
PC – programme C++
(envoie les matrices A et B, reçoit C)
          │
          ▼
Quartus STP + script Tcl
(pilote la communication par JTAG)
          │
          ▼
USB-Blaster
(liaison physique JTAG)
          │
          ▼
Virtual JTAG
(registres de communication à l'intérieur du FPGA)
          │
          ▼
Réseau systolique 4 × 4
(effectue la multiplication matricielle)
```

### 6.2 Le rôle de chaque composant

**A. C++ : l'interface côté ordinateur**

Le C++ commande l'expérience depuis le PC. Ses responsabilités sont de :

- lire ou générer les matrices A et B ;
- envoyer leurs valeurs au FPGA ;
- démarrer le calcul ;
- récupérer la matrice résultat C ;
- afficher le résultat dans le terminal.

Par exemple : $A_{4\times4} \times B_{4\times4} = C_{4\times4}$. Le programme C++ n'effectue pas lui-même la multiplication matricielle : c'est le FPGA qui s'en charge.

**B. Tcl : le contrôleur de communication**

Tcl est un langage de script pris en charge par Quartus. Nous l'utilisons pour communiquer avec le FPGA par l'interface JTAG. Ses responsabilités sont de :

- se connecter à l'USB-Blaster ;
- accéder à l'interface Virtual JTAG ;
- écrire les valeurs des matrices dans les registres du FPGA ;
- envoyer un signal de démarrage ;
- lire les résultats du calcul ;
- sauvegarder les résultats dans un fichier tel que `result.txt`.

Tcl joue essentiellement le rôle de pont entre le C++ et le FPGA.

**C. USB-Blaster : la connexion physique**

L'USB-Blaster relie l'ordinateur au FPGA par l'interface JTAG. Il permet aux outils Quartus de communiquer avec le FPGA et de le programmer. Deux opérations sont à distinguer :

1. la **configuration du FPGA** : le chargement du fichier `.sof` pour configurer le FPGA ;
2. la **communication JTAG** : l'échange de données avec l'interface Virtual JTAG après la configuration.

Ces deux opérations sont différentes, même si elles utilisent la même connexion physique.

**D. Virtual JTAG : l'interface de communication interne**

Au lieu d'utiliser des broches physiques du FPGA pour envoyer toutes les valeurs des matrices, nous utilisons une interface JTAG interne. Le module Virtual JTAG permet au PC d'accéder à des registres de communication situés à l'intérieur du FPGA. Ces registres peuvent contenir par exemple :

- la matrice A ;
- la matrice B ;
- un signal de démarrage ;
- un état d'avancement du calcul ;
- la matrice C.

**E. Le réseau systolique : l'unité de calcul**

C'est l'accélérateur matériel proprement dit. Une fois que le FPGA a reçu les matrices A et B, le réseau systolique effectue la multiplication. Chaque processing element (PE) réalise des opérations de multiplication-accumulation et échange des données avec ses voisins. La matrice résultat est stockée dans des registres et mise à disposition de l'interface de communication.

### 6.3 Déroulement complet du processus

Le processus se fait en deux phases.

**Phase 1 : configuration du FPGA**

1. Compiler le projet Verilog avec Quartus.
2. Générer le fichier de programmation `.sof`.
3. Connecter l'USB-Blaster au Cyclone II.
4. Utiliser `quartus_pgm` pour charger le fichier `.sof`.
5. Le FPGA est configuré et prêt à exécuter le circuit conçu.

**Phase 2 : multiplication matricielle**

1. Le C++ prépare les matrices A et B.
2. Le C++ lance le script de communication Tcl.
3. Tcl se connecte au FPGA par Quartus STP et l'USB-Blaster.
4. Les matrices sont transférées dans les registres du FPGA.
5. Le signal de démarrage active le réseau systolique.
6. Le FPGA calcule la matrice C.
7. Tcl récupère le résultat et l'écrit dans `result.txt`.
8. Le C++ lit `result.txt` et affiche la matrice résultat.

### 6.4 Les commandes Quartus

Voici les principales commandes de ce processus :

| Commande | Rôle |
|---|---|
| `quartus_sh --flow compile top` | Compile le projet Verilog |
| `quartus_pgm` | Programme le FPGA |
| `quartus_stp -t communication.tcl` | Exécute le script de communication Tcl |

La première commande génère le fichier de configuration du FPGA (`.sof`). La deuxième charge cette configuration dans le Cyclone II. La troisième lance le processus de communication.

### 6.5 Architecture finale

Le projet complet suit le principe suivant :

- **C++** : interface logicielle ;
- **Tcl** : gestion de la communication ;
- **Quartus STP** : logiciel de contrôle JTAG ;
- **USB-Blaster** : communication physique ;
- **Virtual JTAG** : communication interne au FPGA ;
- **Verilog** : description matérielle du réseau systolique ;
- **Cyclone II** : exécute la multiplication matricielle.

*Référence : exemple de programmation d'un FPGA Altera avec Intel Quartus, github.com/altaga/Intel-FPGA-Quartus.*

---

## Conclusion

Nous avons construit un accélérateur matériel de multiplication matricielle, de la porte logique jusqu'au FPGA : un additionneur complet et un multiplieur en Verilog structurel, un MAC qui accumule les produits, une cellule de calcul (PE) qui retransmet les données à ses voisins, puis un réseau 4 × 4 vérifié par simulation avec Icarus Verilog.

> **L'idée importante.** Nous construisons un accélérateur matériel qui peut être commandé par une application C++ ordinaire. Le PC gère les données, tandis que le FPGA effectue le calcul parallèle.
