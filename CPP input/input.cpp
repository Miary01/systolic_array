#include "design.h"
int main(){
    int a[4][4],b[4][4];
    display();
    input(a,"A");
    input(b,"B");
    initializeData(a,b);
    execute_systolic();
    return 0;
}