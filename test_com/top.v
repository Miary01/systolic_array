module top;
    // Virtual JTAG signals
    wire tck;
    wire tdi;
    wire tdo;

    wire [1:0] ir_in;

    wire cdr;
    wire sdr;
    wire udr;
    wire e1dr;

    // Instructions
    localparam WRITE = 2'b01;
    localparam READ  = 2'b10;

    // Data registers
    reg [4:0] shift_reg = 5'b00000;
    reg [3:0] input_reg = 4'b0000;
    reg [4:0] result_reg = 5'b00000;

    // Virtual JTAG instance
    sld_virtual_jtag #(
        .sld_auto_instance_index("NO"),
        .sld_instance_index(0),
        .sld_ir_width(2)
    ) virtual_jtag_inst (
        .tck(tck),
        .tdi(tdi),
        .tdo(tdo),

        .ir_in(ir_in),
        .ir_out(2'b00),

        .virtual_state_cdr(cdr),
        .virtual_state_sdr(sdr),
        .virtual_state_udr(udr),
        .virtual_state_e1dr(e1dr)
    );

    // Data register
    always @(posedge tck) begin

        // Capture result when READ is selected
        if (cdr && ir_in == READ) begin
            shift_reg <= result_reg;
        end

        // Receive data from computer
        else if (sdr) begin
            shift_reg <= {tdi, shift_reg[4:1]};
        end

        // Store input and perform computation
        else if (e1dr && ir_in == WRITE) begin

            input_reg <= shift_reg[3:0];

            // Multiply input by 2
            result_reg <= {shift_reg[3:0], 1'b0};

        end

    end

    // Send serial data to computer
    assign tdo = shift_reg[0];

endmodule
