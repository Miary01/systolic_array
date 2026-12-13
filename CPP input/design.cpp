#include "design.h"
void display() {
    cout << "\n";
    cout << "  +--------------------------------------------------+\n";
    cout << "  |                                                  |\n";
    cout << "  |          4x4 SYSTOLIC ARRAY PROJECT              |\n";
    cout << "  |                                                  |\n";
    cout << "  |--------------------------------------------------|\n";
    cout << "  |                                                  |\n";
    cout << "  |  MATRIX MULTIPLICATION                           |\n";
    cout << "  |                                                  |\n";
    cout << "  |       A  x  B  =  C                              |\n";
    cout << "  |                                                  |\n";
    cout << "  |--------------------------------------------------|\n";
    cout << "  |                                                  |\n";
    cout << "  |  Processing Elements : 16                        |\n";
    cout << "  |  Input Width         : 4 bits                    |\n";
    cout << "  |  Accumulator Width   : 12 bits                   |\n";
    cout << "  |                                                  |\n";
    cout << "  |--------------------------------------------------|\n";
    cout << "  |                                                  |\n";
    cout << "  |  SYSTEM INITIALIZATION...                        |\n";
    cout << "  |                                                  |\n";
    cout << "  +--------------------------------------------------+\n\n";
}
void input(int matrix[4][4], string name) {
    string data;
    while (true) {
    cout << "\nEnter matrix " << name << " : ";
        getline(cin, data);
        stringstream ss(data);
        char c;
        int value;
        bool valid = true;
        ss >> ws;
        if (!ss.get(c) || c != '[') valid = false;
        for (int i = 0; i < 4 && valid; i++) {
            ss >> ws;
            if (!ss.get(c) || c != '[') {
                valid = false;
                break;
            }
            for (int j = 0; j < 4 && valid; j++) {
                ss >> ws;
                if (!(ss >> value)) {
                    valid = false;
                    break;
                }
                if (value < 0 || value > 15) {
                    valid = false;
                    break;
                }
                matrix[i][j] = value;
                ss >> ws;
                if (j < 3) {
                    if (!ss.get(c) || c != ',')
                        valid = false;
                }
            }
            ss >> ws;
            if (valid && (!ss.get(c) || c != ']'))
                valid = false;
            if (valid && i < 3) {
                ss >> ws;
                if (!ss.get(c) || c != ',')
                    valid = false;
            }
        }
        ss >> ws;
        if (valid && (!ss.get(c) || c != ']'))
            valid = false;
        ss >> ws;
        if (valid && !ss.eof())
            valid = false;

        if (valid) {
            cout << "\nMatrix " << name << " successfully extracted!\n";
            break;
        }
        cout << "\nERROR: Invalid matrix!\n";
        cout << "Expected format: [[1,2,3,4],[...],[...],[...]]\n";
        cout << "Values must be integers between 0 and 15.\n";
    }
}
void initializeData(int A[4][4], int B[4][4]) {
    ofstream file("data.txt");
    if (!file.is_open()) {
        cout << "ERROR: Cannot create data.txt\n";
        return;
    }
    for (int i = 0; i < 4; i++) {
        for (int j = 0; j < 4; j++) {
            file << bitset<4>(A[i][j]) << '\n';
        }
    }
    for (int i = 0; i < 4; i++) {
        for (int j = 0; j < 4; j++) {
            file << bitset<4>(B[i][j]) << '\n';
        }
    }
    file.close();
    cout << "\nData initialization completed...\n";
}
void execute_systolic(){
    system("..\\..\\bin\\vvp systolic");
}