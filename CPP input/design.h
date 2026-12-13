#ifndef _DESIGN_
#define _DESIGN_
#include <iostream>
#include <string>
#include <sstream>
#include <limits>
#include <cctype>
#include <fstream>
#include <bitset>
#include <cstdlib>
using namespace std;
void display();
void input(int matrix[4][4],string name);
void initializeData(int A[4][4], int B[4][4]);
void execute_systolic();
#endif
