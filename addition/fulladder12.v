module fulladder12(
    input [11:0] A,
    input [11:0] B,
    input C_in,
    output [11:0] Sum,
    output C_out
);

wire [10:0] c;
genvar i;
generate
    for (i = 0; i < 12; i = i + 1) begin : FA
        if (i == 0) begin
            fullad FA0(Sum[i], c[i], A[i], B[i], C_in);
        end
        else if (i == 11) begin
            fullad FA11(Sum[i], C_out, A[i], B[i], c[i-1]);
        end
        else begin
            fullad FAx(Sum[i], c[i], A[i], B[i], c[i-1]);
        end
    end
endgenerate
endmodule
