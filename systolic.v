
module systolic;
    // Input matrices
    reg [3:0] A [0:15];
    reg [3:0] B [0:15];
    // Output matrix
    wire [11:0] C [0:3][0:3];
    // Systolic data buses
    wire [3:0] a_bus [0:3][0:4];
    wire [3:0] b_bus [0:4][0:3];
    // Forwarding signals
    wire [3:0] a_forward [0:3][0:3];
    wire [3:0] b_forward [0:3][0:3];
    reg clk;
    reg reset;
    reg done;
    reg [4:0] cycle_count;
    integer file;
    integer status;
    integer i;
    integer j;
    reg [3:0] value;
    // Clock generation
    initial begin
        clk = 0;
        forever #5 clk = ~clk;
    end
    // Load matrices
    initial begin
        reset = 1;
        done = 0;
        file = $fopen("data.txt", "r");
        if (file == 0) begin
            $display("ERROR: Cannot open data.txt");
            $finish;
        end
        // Load matrix A
        for (i = 0; i < 16; i = i + 1) begin
            status = $fscanf(file, "%b", value);
            if (status != 1) begin
                $display("ERROR reading matrix A");
                $finish;
            end
            A[i] = value;
        end
        // Load matrix B
        for (i = 0; i < 16; i = i + 1) begin
            status = $fscanf(file, "%b", value);
            if (status != 1) begin
                $display("ERROR reading matrix B");
                $finish;
            end
            B[i] = value;
        end
        $fclose(file);
        $display("Matrices loaded!");

        // Release reset
        #10 reset = 0;
        // Wait until computation is finished
        wait(done == 1);
        #1;
        $display("\nRESULT MATRIX C:");
        for (i = 0; i < 4; i = i + 1) begin
            for (j = 0; j < 4; j = j + 1) begin
                $write("%5d ", C[i][j]);
            end
            $display("");
        end
        $finish;
    end
    // Cycle controller
    always @(posedge clk or posedge reset) begin
        if (reset) begin
            cycle_count <= 0;
            done <= 0;
        end
        else if (!done) begin
            if (cycle_count == 12)
                done <= 1;
            else
                cycle_count <= cycle_count + 1'b1;
        end
    end

    // =========================================
    // INPUT SKEWING
    // =========================================
    genvar r, col;

    generate
        // Inject A into the left side
        for (r = 0; r < 4; r = r + 1) begin : ROW_INPUT
            assign a_bus[r][0] =
                (cycle_count >= r && cycle_count < r+4)
                ? A[r*4 + cycle_count-r]
                : 4'b0000;
        end
        // Inject B into the top side
        for (col = 0; col < 4; col = col + 1) begin : COL_INPUT
            assign b_bus[0][col] =
                (cycle_count >= col && cycle_count < col+4)
                ? B[(cycle_count-col)*4 + col]
                : 4'b0000;
        end
    endgenerate
    // =========================================
    // 4x4 PROCESSING ELEMENTS
    // =========================================
    generate
        for (r = 0; r < 4; r = r + 1) begin : PE_ROW
            for (col = 0; col < 4; col = col + 1) begin : PE_COL
                PE PE_UNIT (.clk(clk),.reset(reset),.a_in(a_bus[r][col]),.b_in(b_bus[r][col]),.a_out(a_forward[r][col]),.b_out(b_forward[r][col]),.c(C[r][col]));
                // A moves horizontally
                assign a_bus[r][col+1] =
                    a_forward[r][col];
                // B moves vertically
                assign b_bus[r+1][col] =
                    b_forward[r][col];
            end
        end
    endgenerate
endmodule
