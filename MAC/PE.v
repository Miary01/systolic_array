
module PE(
    input clk,
    input reset,
    input [3:0] a_in,
    input [3:0] b_in,
    output reg [3:0] a_out,
    output reg [3:0] b_out,
    output [11:0] c
);
    // Forward A horizontally and B vertically
    always @(posedge clk or posedge reset) begin
        if (reset) begin
            a_out <= 0;
            b_out <= 0;
        end
        else begin
            a_out <= a_in;
            b_out <= b_in;
        end
    end
    // Your existing MAC
    mac MAC1(.clk(clk),.reset(reset),.a(a_in),.b(b_in),.c(c));
endmodule
