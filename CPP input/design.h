
#ifndef DESIGN_H
#define DESIGN_H

#include <iostream>
#include <string>

using namespace std;

// Afficher une matrice 4x4
void afficherMatrice(const int M[4][4], string nom);

// Lire une matrice saisie par l'utilisateur
bool lireMatrice(int M[4][4], string nom);

// Créer le fichier contenant les 32 valeurs binaires
bool creerData(int A[4][4], int B[4][4]);

// Lancer Quartus SignalTap et le script Tcl
bool executerFPGA();

// Lire les 16 résultats envoyés par le FPGA
bool lireResultat(int C[4][4]);

#endif

