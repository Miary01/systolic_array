
#include "design.h"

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

    // 1. Saisie des matrices
    lireMatrice(A, "A");
    lireMatrice(B, "B");

    afficherMatrice(A, "A");
    afficherMatrice(B, "B");

    // 2. Préparation des données binaires
    if (!creerData(A, B))
        return 1;

    // 3. Transmission et calcul sur le FPGA
    if (!executerFPGA())
        return 1;

    // 4. Récupération du résultat
    if (!lireResultat(C))
        return 1;

    // 5. Affichage final
    cout << "\n========================================\n";
    cout << "          RESULTAT FPGA : A x B\n";
    cout << "========================================\n";

    afficherMatrice(C, "C");

    cout << "\nCalcul termine avec succes !\n";

    return 0;
}
