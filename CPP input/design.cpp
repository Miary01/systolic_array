
#include "design.h"

#include <fstream>
#include <sstream>
#include <bitset>
#include <cstdlib>

// Chemin vers Quartus SignalTap
const string QUARTUS_STP =
    "/home/pyh/altera/13.0sp1/quartus/bin/quartus_stp";


// Afficher une matrice 4x4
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


// Lire une matrice au format [[1,2,3,4],...]
bool lireMatrice(int M[4][4], string nom) {

    string ligne;

    while (true) {

        cout << "\nEntrer la matrice " << nom << " : ";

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

            cout << "Matrice " << nom
                 << " correctement saisie.\n";

            return true;
        }

        cout << "Erreur : format incorrect ou valeur hors de [0,15].\n";

        cout << "Exemple : [[1,2,3,4],[4,5,6,7],[3,6,7,8],[3,6,7,1]]\n";
    }
}


// Créer le fichier contenant les 32 valeurs binaires
bool creerData(int A[4][4], int B[4][4]) {

    ofstream fichier("data.txt");

    if (!fichier.is_open()) {

        cerr << "Erreur : impossible de creer data.txt\n";

        return false;
    }

    // Écrire les 16 valeurs de la matrice A
    for (int i = 0; i < 4; i++) {

        for (int j = 0; j < 4; j++) {

            fichier << bitset<4>(A[i][j]) << '\n';
        }
    }

    // Écrire les 16 valeurs de la matrice B
    for (int i = 0; i < 4; i++) {

        for (int j = 0; j < 4; j++) {

            fichier << bitset<4>(B[i][j]) << '\n';
        }
    }

    fichier.close();

    cout << "\n32 valeurs binaires preparees dans data.txt.\n";

    return true;
}


// Lancer automatiquement Quartus SignalTap et le script Tcl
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


// Lire les 16 résultats produits par le FPGA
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
