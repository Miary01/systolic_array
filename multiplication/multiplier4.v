module multiplier4(
    input [3:0] A,
    input [3:0] B,
    output [7:0] Product,
    output C_out
);

    // 1. Partial products
    wire [3:0] P0, P1, P2, P3;
    // P0
    and(P0[0], A[0], B[0]);
    and(P0[1], A[1], B[0]);
    and(P0[2], A[2], B[0]);
    and(P0[3], A[3], B[0]);
    // P1
    and(P1[0], A[0], B[1]);
    and(P1[1], A[1], B[1]);
    and(P1[2], A[2], B[1]);
    and(P1[3], A[3], B[1]);
    // P2
    and(P2[0], A[0], B[2]);
    and(P2[1], A[1], B[2]);
    and(P2[2], A[2], B[2]);
    and(P2[3], A[3], B[2]);
    // P3
    and(P3[0], A[0], B[3]);
    and(P3[1], A[1], B[3]);
    and(P3[2], A[2], B[3]);
    and(P3[3], A[3], B[3]);
    // 2. Shifted partial products
    wire [7:0] PP0, PP1, PP2, PP3;
    assign PP0 = {4'b0000, P0};
    assign PP1 = {3'b000, P1, 1'b0};
    assign PP2 = {2'b00, P2, 2'b00};
    assign PP3 = {1'b0, P3, 3'b000};
    // 3. Intermediate sums
    wire [7:0] S1, S2;
    wire C1, C2;
    // 4. Add partial products
    // First addition
    fulladder8 FA0(PP0, PP1, 1'b0, S1, C1);
    // Second addition
    fulladder8 FA1(S1, PP2, 1'b0, S2, C2);
    // Third addition
    fulladder8 FA2(S2, PP3, 1'b0, Product, C_out);
endmodule