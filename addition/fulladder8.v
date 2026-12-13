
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
