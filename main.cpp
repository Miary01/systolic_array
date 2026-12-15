
#include <iostream>
#include <fstream>
#include <sstream>
#include <string>
#include <bitset>
#include <cstdlib>

using namespace std;

const string QUARTUS_STP =
    "/home/pyh/altera/13.0sp1/quartus/bin/quartus_stp";

void afficherMatrice(const int M[4][4], string nom) {
    cout << "\nMatrice " << nom << " :\n";

    for (int i = 0; i < 4; i++) {
        cout << "| ";
        for (int j = 0; j < 4; j++) {
            cout << M[i][j] << "\t";
        }
        cout << "|\n";
    }
}

// Lit une matrice au format [[1,2,3,4],...]
bool lireMatrice(int M[4][4], string nom) {
    string ligne;

    while (true) {
        cout << "\nEntrer la matrice " << nom
             << " : ";

        getline(cin, ligne);

        stringstream ss(ligne);
        char c;
        int valeur;
        bool valide = true;

        ss >> ws;

        if (!ss.get(c) || c != '[')
            valide = false;

        for (int i = 0; i < 4 && valide; i++) {
            ss >> ws;

            if (!ss.get(c) || c != '[') {
                valide = false;
                break;
            }

            for (int j = 0; j < 4 && valide; j++) {
                ss >> ws;

                if (!(ss >> valeur) || valeur < 0 || valeur > 15) {
                    valide = false;
                    break;
                }

                M[i][j] = valeur;

                ss >> ws;

                if (j < 3) {
                    if (!ss.get(c) || c != ',')
                        valide = false;
                }
            }

            ss >> ws;

            if (valide && (!ss.get(c) || c != ']'))
                valide = false;

            if (valide && i < 3) {
                ss >> ws;

                if (!ss.get(c) || c != ',')
                    valide = false;
            }
        }

        ss >> ws;

        if (valide && (!ss.get(c) || c != ']'))
            valide = false;

        ss >> ws;

        if (valide && !ss.eof())
            valide = false;

        if (valide) {
            cout << "Matrice " << nom << " correctement saisie.\n";
            return true;
        }

        cout << "Erreur : format incorrect ou valeur hors de [0,15].\n";
        cout << "Exemple : [[1,2,3,4],[4,5,6,7],[3,6,7,8],[3,6,7,1]]\n";
    }
}

// Crée le fichier contenant les 32 valeurs binaires.
bool creerData(int A[4][4], int B[4][4]) {
    ofstream fichier("data.txt");

    if (!fichier.is_open()) {
        cerr << "Erreur : impossible de creer data.txt\n";
        return false;
    }

    for (int i = 0; i < 4; i++) {
        for (int j = 0; j < 4; j++) {
            fichier << bitset<4>(A[i][j]) << '\n';
        }
    }

    for (int i = 0; i < 4; i++) {
        for (int j = 0; j < 4; j++) {
            fichier << bitset<4>(B[i][j]) << '\n';
        }
    }

    fichier.close();

    cout << "\n32 valeurs binaires preparees dans data.txt.\n";
    return true;
}

// Lance automatiquement Quartus SignalTap et le script Tcl.
bool executerFPGA() {
    cout << "\n========================================\n";
    cout << "Transmission des matrices au FPGA...\n";
    cout << "========================================\n\n";

    string commande =
        "\"" + QUARTUS_STP + "\" -t communication.tcl";

    int resultat = system(commande.c_str());

    if (resultat != 0) {
        cerr << "\nErreur pendant la communication JTAG.\n";
        return false;
    }

    return true;
}

// Lit les 16 résultats produits par le FPGA.
bool lireResultat(int C[4][4]) {
    ifstream fichier("output.txt");

    if (!fichier.is_open()) {
        cerr << "Erreur : output.txt introuvable.\n";
        return false;
    }

    string entete;
    getline(fichier, entete);

    for (int i = 0; i < 4; i++) {
        for (int j = 0; j < 4; j++) {
            if (!(fichier >> C[i][j])) {
                cerr << "Erreur : resultat FPGA incomplet.\n";
                return false;
            }

            if (C[i][j] < 0 || C[i][j] > 4095) {
                cerr << "Erreur : valeur de resultat invalide.\n";
                return false;
            }
        }
    }

    return true;
}

int main() {
    int A[4][4];
    int B[4][4];
    int C[4][4];

    cout << "\n";
    cout << "========================================\n";
    cout << "       4x4 SYSTOLIC ARRAY PROJECT\n";
    cout << "========================================\n";
    cout << "  FPGA : Altera Cyclone II EP2C5\n";
    cout << "  Communication : USB-Blaster / JTAG\n";
    cout << "  Entrees : 4 bits\n";
    cout << "  Accumulation : 12 bits\n";
    cout << "========================================\n";

    // 1. Saisie des matrices.
    lireMatrice(A, "A");
    lireMatrice(B, "B");

    afficherMatrice(A, "A");
    afficherMatrice(B, "B");

    // 2. Préparation des données binaires.
    if (!creerData(A, B))
        return 1;

    // 3. Transmission et calcul sur le FPGA.
    if (!executerFPGA())
        return 1;

    // 4. Récupération du résultat.
    if (!lireResultat(C))
        return 1;

    // 5. Affichage final.
    cout << "\n========================================\n";
    cout << "          RESULTAT FPGA : A x B\n";
    cout << "========================================\n";

    afficherMatrice(C, "C");

    cout << "\nCalcul termine avec succes !\n";

    return 0;
}
