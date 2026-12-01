module next_pc_tb;


    logic clk = 0;
    always #5 clk <= ~clk;

    int tests  = 0;
    int errors = 0;

    logic        reset;
    logic [31:0] imm;
    logic        taken;
    logic        branch;
    logic        jal;
    logic        jalr;
    logic [30:0] alu_result;    // only need alu_result [31:1] because bit0 is set to 0
    logic [31:0] curr_pc;
    logic [31:0] pc_4;

    next_pc dut(
        .clk (clk),
        .reset (reset),
        .imm (imm),
        .taken (taken),
        .branch (branch),
        .jal (jal),
        .jalr (jalr),
        .alu_result (alu_result),
        .curr_pc (curr_pc),
        .pc_4 (pc_4)
    );

    task automatic check(input string label, input logic in_reset, input logic in_branch, input logic in_taken, input logic in_jal, input logic in_jalr, input logic [31:0] in_imm, input logic [30:0] in_alu_result, input logic [31:0] exp_curr_pc, input logic [31:0] exp_pc_4);
        reset = in_reset;
        branch = in_branch;
        taken = in_taken;
        jal = in_jal;
        jalr = in_jalr;
        imm = in_imm;
        alu_result = in_alu_result;
        #1;
        tests++;
        @(posedge clk); #1;
        if(curr_pc !== exp_curr_pc || pc_4 !== exp_pc_4) begin
            errors++;
            $display("FAIL [%s]: reset = %b, branch = %b, taken = %b, jal = %b, jalr = %b, imm = %h, alu_result = %h | expected: curr_pc = %h, pc_4 = %h | got: curr_pc = %h, pc_4 = %h",
                label, reset, branch, taken, jal, jalr, imm, alu_result, exp_curr_pc, exp_pc_4, curr_pc, pc_4);
        end
    endtask

    initial begin
        //     label                   rst br tk jal jalr imm            alu_result     exp_pc         exp_pc_4
        check("1a jalr",               0,  0, 0, 0,  1,   32'h0000_0020, 31'h0000_0020, 32'h0000_0040, 32'h0000_0044);
        check("1b reset",              1,  1, 0, 0,  0,   32'h0000_1234, 31'h0000_0777, 32'h0000_0000, 32'h0000_0004);
        check("1c increment",          0,  0, 0, 0,  0,   32'h0000_1234, 31'h0000_0777, 32'h0000_0004, 32'h0000_0008);
        check("1d reset",              1,  1, 0, 0,  0,   32'h0000_1234, 31'h0000_0777, 32'h0000_0000, 32'h0000_0004);
        check("2a branch taken",       0,  1, 1, 0,  0,   32'h0000_0040, 31'h0000_0040, 32'h0000_0040, 32'h0000_0044);
        check("2b branch not taken",   0,  1, 0, 0,  0,   32'h0000_0010, 31'h0000_0010, 32'h0000_0044, 32'h0000_0048);
        check("2c reset",              1,  0, 0, 0,  0,   32'h0000_1234, 31'h0000_0777, 32'h0000_0000, 32'h0000_0004);
        check("3a jal",                0,  0, 0, 1,  0,   32'h0000_0008, 31'h0000_0008, 32'h0000_0008, 32'h0000_000C);
        check("3b reset",              1,  0, 0, 0,  0,   32'h0000_1234, 31'h0000_0777, 32'h0000_0000, 32'h0000_0004);
        check("3c jalr",               0,  0, 0, 0,  1,   32'h0000_0040, 31'h0000_0040, 32'h0000_0080, 32'h0000_0084);
        check("3d reset",              1,  0, 0, 0,  0,   32'h0000_1234, 31'h0000_0777, 32'h0000_0000, 32'h0000_0004);
        check("4a taken without branch",0, 0, 1, 0,  0,   32'h0000_0100, 31'h0000_0777, 32'h0000_0004, 32'h0000_0008);
        check("4b increment",          0,  0, 0, 0,  0,   32'h0000_1234, 31'h0000_0777, 32'h0000_0008, 32'h0000_000C);
        check("4c backward branch",    0,  1, 1, 0,  0,   32'hFFFF_FFF8, 31'h0000_0000, 32'h0000_0000, 32'h0000_0004);
        check("4d reset",              1,  0, 0, 0,  0,   32'h0000_1234, 31'h0000_0777, 32'h0000_0000, 32'h0000_0004);
        check("4e reset held",         1,  0, 0, 0,  0,   32'h0000_1234, 31'h0000_0777, 32'h0000_0000, 32'h0000_0004);

        if (errors == 0)
            $display("PASS: all %0d tests passed", tests);
        else
            $fatal(1, "FAILED: %0d of %0d tests failed", errors, tests);
        $finish;
    end
endmodule
