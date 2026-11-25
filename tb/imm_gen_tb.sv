module imm_gen_tb;
    import rv32i_pkg::*;

/* verilator lint_off UNUSEDSIGNAL */
    logic [31:0] instr;
    logic [2:0]  imm_sel;
    logic [31:0] imm;

    int tests  = 0;
    int errors = 0;

    imm_gen dut (
        .instr  (instr[31:7]),   // use .instr(instr) if you kept a 32-bit port
        .imm_sel(imm_sel),
        .imm    (imm)
    );

    task automatic check(
        input string       label,
        input logic [31:0] in_instr,
        input logic [2:0]  in_sel,
        input logic [31:0] exp_imm
    /* verilator lint_on UNUSEDSIGNAL */
    );
        instr   = in_instr;
        imm_sel = in_sel;
        #1;
        tests++;
        if (imm !== exp_imm) begin
            errors++;
            $display("FAIL [%s]: instr=%h sel=%0d | got imm=%h | expected imm=%h",
                     label, in_instr, in_sel, imm, exp_imm);
        end
    endtask

    initial begin
        check("addi -1",      32'hFFF0_0293, IMM_I, 32'hFFFF_FFFF);
        check("addi 2047",    32'h7FF0_0293, IMM_I, 32'h0000_07FF);
        check("sw 8",         32'h0061_2423, IMM_S, 32'h0000_0008);
        check("sw -8",        32'hFE61_2C23, IMM_S, 32'hFFFF_FFF8);
        check("beq -16",      32'hFE20_88E3, IMM_B, 32'hFFFF_FFF0);
        check("beq +16",      32'h0020_8863, IMM_B, 32'h0000_0010);
        check("beq +2048",    32'h0020_80E3, IMM_B, 32'h0000_0800);
        check("jal 2048",     32'h0010_00EF, IMM_J, 32'h0000_0800);
        check("jal -2048",    32'h801F_F0EF, IMM_J, 32'hFFFF_F800);
        check("lui 0xDEADB",  32'hDEAD_B537, IMM_U, 32'hDEAD_B000);
        check("lui 0x12345",  32'h1234_5537, IMM_U, 32'h1234_5000);

        if (errors == 0)
            $display("PASS: all %0d tests passed", tests);
        else
            $fatal(1, "FAILED: %0d of %0d tests failed", errors, tests);
        $finish;
    end

endmodule
