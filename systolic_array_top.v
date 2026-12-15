// Hardware top level for Cyclone II + USB-Blaster + Virtual JTAG.
// Data protocol:
//   IR=1 : shift 128 bits (32 nibbles). Nibble 0 is A[0][0],
//          nibble 15 is A[3][3], nibble 16 is B[0][0], ..., nibble 31 B[3][3].
//   IR=2 : shift one dummy bit; Update-DR starts the computation.
//   IR=0 : Capture-DR returns done in bit 0.
//   IR=3 : Capture-DR loads the 16 results (16 x 12 bits), C[0][0] first.

module systolic_array_top (
    input wire CLOCK_50
);

    localparam IR_STATUS = 2'b00;
    localparam IR_WRITE  = 2'b01;
    localparam IR_START  = 2'b10;
    localparam IR_READ   = 2'b11;

    wire tck;
    wire tdi;
    wire tdo;
    wire [1:0] ir_in;
    wire [1:0] ir_out;
    wire virtual_state_cdr;
    wire virtual_state_sdr;
    wire virtual_state_e1dr;
    wire virtual_state_pdr;
    wire virtual_state_e2dr;
    wire virtual_state_udr;
    wire virtual_state_cir;
    wire virtual_state_uir;

    // Virtual JTAG interface. Instance index 0 is used by communication.tcl.
    sld_virtual_jtag #(
        .sld_auto_instance_index("NO"),
        .sld_instance_index(0),
        .sld_ir_width(2)
    ) virtual_jtag (
        .tck(tck),
        .tdi(tdi),
        .tdo(tdo),
        .ir_in(ir_in),
        .ir_out(ir_out),
        .virtual_state_cdr(virtual_state_cdr),
        .virtual_state_sdr(virtual_state_sdr),
        .virtual_state_e1dr(virtual_state_e1dr),
        .virtual_state_pdr(virtual_state_pdr),
        .virtual_state_e2dr(virtual_state_e2dr),
        .virtual_state_udr(virtual_state_udr),
        .virtual_state_cir(virtual_state_cir),
        .virtual_state_uir(virtual_state_uir)
    );

    reg done_meta = 1'b0;
    reg done_sync = 1'b0;

    // Separate JTAG shift registers: 128-bit input and 192-bit output.
    reg [127:0] write_shift = 128'd0;
    reg [191:0] read_shift = 192'd0;

    reg [127:0] matrix_data = 128'd0;
    reg start_toggle = 1'b0;

    wire [191:0] result_bus;
    wire core_done;

    // TDO sends the least-significant bit first.
    assign tdo = (ir_in == IR_WRITE) ? write_shift[0] : read_shift[0];

    // JTAG/TCK domain: capture, shift and update the Virtual-JTAG registers.
    always @(posedge tck) begin
        if (virtual_state_cdr) begin
            case (ir_in)
                IR_STATUS: read_shift <= {191'd0, done_sync};
                IR_READ:   read_shift <= result_bus;
                default:   read_shift <= 192'd0;
            endcase
        end
        else if (virtual_state_sdr) begin
            if (ir_in == IR_WRITE)
                write_shift <= {tdi, write_shift[127:1]};
            else
                read_shift <= {tdi, read_shift[191:1]};
        end

        if (virtual_state_udr) begin
            if (ir_in == IR_WRITE)
                matrix_data <= write_shift;
            else if (ir_in == IR_START)
                start_toggle <= ~start_toggle;
        end
    end

    // Synchronize the JTAG start request and completion flag to CLOCK_50.
    reg start_meta = 1'b0;
    reg start_sync = 1'b0;
    reg start_seen = 1'b0;
    reg start_pulse = 1'b0;
    always @(posedge CLOCK_50) begin
        start_meta <= start_toggle;
        start_sync <= start_meta;

        if (start_sync != start_seen) begin
            start_seen <= start_sync;
            start_pulse <= 1'b1;
        end
        else begin
            start_pulse <= 1'b0;
        end

        done_meta <= core_done;
        done_sync <= done_meta;
    end

    systolic_array_core core (
        .clk(CLOCK_50),
        .start(start_pulse),
        .matrix_data(matrix_data),
        .result_bus(result_bus),
        .done(core_done)
    );

endmodule


// 4x4 systolic array. A moves from left to right; B moves from top to bottom.
module systolic_array_core (
    input wire clk,
    input wire start,
    input wire [127:0] matrix_data,
    output wire [191:0] result_bus,
    output reg done
);

    reg [4:0] cycle_count = 5'd0;
    reg reset_pe = 1'b0;
    reg busy = 1'b0;

    wire [3:0] A [0:15];
    wire [3:0] B [0:15];

    wire [3:0] a_bus [0:3][0:4];
    wire [3:0] b_bus [0:4][0:3];
    wire [3:0] a_forward [0:3][0:3];
    wire [3:0] b_forward [0:3][0:3];
    wire [11:0] C [0:3][0:3];

    // Each matrix element occupies one 4-bit nibble in matrix_data.
    genvar k;
    generate
        for (k = 0; k < 16; k = k + 1) begin : UNPACK_INPUTS
            assign A[k] = matrix_data[k*4 +: 4];
            assign B[k] = matrix_data[(k+16)*4 +: 4];
        end
    endgenerate

    // The PE registers are reset before every new matrix multiplication.
    // 13 active cycles are sufficient for the 4x4 skewed systolic schedule.
    always @(posedge clk) begin
        if (start) begin
            cycle_count <= 5'd0;
            reset_pe <= 1'b1;
            busy <= 1'b1;
            done <= 1'b0;
        end
        else if (busy) begin
            if (reset_pe) begin
                reset_pe <= 1'b0;
            end
            else if (cycle_count == 5'd12) begin
                busy <= 1'b0;
                done <= 1'b1;
            end
            else begin
                cycle_count <= cycle_count + 1'b1;
            end
        end
    end

    genvar r, c;
    generate
        // Skew each row of A by its row number.
        for (r = 0; r < 4; r = r + 1) begin : ROW_INPUT
            assign a_bus[r][0] =
                ((cycle_count >= r) && (cycle_count < r+4))
                ? A[r*4 + cycle_count-r] : 4'b0000;
        end

        // Skew each column of B by its column number.
        for (c = 0; c < 4; c = c + 1) begin : COL_INPUT
            assign b_bus[0][c] =
                ((cycle_count >= c) && (cycle_count < c+4))
                ? B[(cycle_count-c)*4 + c] : 4'b0000;
        end

        for (r = 0; r < 4; r = r + 1) begin : PE_ROW
            for (c = 0; c < 4; c = c + 1) begin : PE_COL
                PE PE_UNIT (
                    .clk(clk),
                    .reset(reset_pe),
                    .a_in(a_bus[r][c]),
                    .b_in(b_bus[r][c]),
                    .a_out(a_forward[r][c]),
                    .b_out(b_forward[r][c]),
                    .c(C[r][c])
                );

                assign a_bus[r][c+1] = a_forward[r][c];
                assign b_bus[r+1][c] = b_forward[r][c];
                assign result_bus[(r*4+c)*12 +: 12] = C[r][c];
            end
        end
    endgenerate

endmodule
