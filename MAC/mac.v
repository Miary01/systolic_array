module mac(
    input clk,
    input reset,
    input [3:0] a,
    input [3:0] b,
    output reg [11:0] c
);
wire [7:0] product;
wire mult_cout;
wire [11:0] extended_product;
wire [11:0] sum;
wire add_cout;
// Multiplication
multiplier4 mult(a, b, product, mult_cout);
// Extend to 12 bits
assign extended_product = {3'b000, mult_cout, product};
// 12-bit addition
fulladder12 adder(extended_product,c, 1'b0,sum,add_cout);
// Accumulator
always @(posedge clk or posedge reset) begin
    if (reset)
        c <= 12'b0;
    else
        c <= sum;
end
endmodule