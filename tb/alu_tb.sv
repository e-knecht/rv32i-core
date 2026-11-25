module alu_tb;


    logic [31:0] a, b, result;
    logic [3:0] alu_control;

    import rv32i_pkg::*;


    int tests = 0;
    int errors = 0;


    alu dut(
        .a              (a),
        .b              (b),
        .result         (result),
        .alu_control    (alu_control)

    );


    task automatic check(
        input logic [31:0] in_a,
        input logic [31:0] in_b,
        input logic [3:0] in_alu_control,
        input logic [31:0] exp_result
    );
        a = in_a;
        b = in_b;
        alu_control = in_alu_control;
        #1;
        tests++;
        if(result !== exp_result) begin
            errors++;
            $display("FAIL: a=%h b=%h alu_control=%h | got result=%h | expected result=%h",
                     in_a, in_b, in_alu_control, result, exp_result);
        end
    endtask

    initial begin

        // ADD
        check(32'h7FFF_FFFF, 32'h0000_0001, ALU_ADD,  32'h8000_0000);  // largest positive + 1
        check(32'hFFFF_FFFF, 32'h0000_0001, ALU_ADD,  32'h0000_0000);  // wraps around to 0
        check(32'hFFFF_FFFF, 32'hFFFF_FFFF, ALU_ADD,  32'hFFFF_FFFE);  // -1 + -1
        check(32'h0000_0000, 32'hDEAD_B000, ALU_ADD,  32'hDEAD_B000);  // 0 + imm (lui)

        // SUB
        check(32'h8000_0000, 32'h0000_0001, ALU_SUB,  32'h7FFF_FFFF);  // most negative - 1
        check(32'h0000_0000, 32'h0000_0001, ALU_SUB,  32'hFFFF_FFFF);  // 0 - 1
        check(32'hFFFF_FFFF, 32'hFFFF_FFFF, ALU_SUB,  32'h0000_0000);  // -1 - (-1)
        check(32'h7FFF_FFFF, 32'hFFFF_FFFF, ALU_SUB,  32'h8000_0000);  // largest positive - (-1)

        // SLL
        check(32'h0000_0001, 32'h0000_0005, ALU_SLL,  32'h0000_0020);  // normal shift
        check(32'h8000_0000, 32'h0000_0000, ALU_SLL,  32'h8000_0000);  // shift by 0
        check(32'h0000_0001, 32'h0000_0020, ALU_SLL,  32'h0000_0001);  // shift by 32: low 5 bits only
        check(32'h0000_0001, 32'h0000_001F, ALU_SLL,  32'h8000_0000);  // shift by 31
        check(32'h8000_0000, 32'h0000_0001, ALU_SLL,  32'h0000_0000);  // 1 shifted out the top

        // SRL
        check(32'h0000_0001, 32'h0000_0001, ALU_SRL,  32'h0000_0000);  // 1 shifted out the bottom
        check(32'hFFFF_FFF0, 32'h0000_0003, ALU_SRL,  32'h1FFF_FFFE);  // negative input: zero-fill
        check(32'h8000_0000, 32'h0000_0020, ALU_SRL,  32'h8000_0000);  // shift by 32: low 5 bits only

        // SRA
        check(32'hFFFF_FFF0, 32'h0000_0003, ALU_SRA,  32'hFFFF_FFFE);  // negative input: sign-fill
        check(32'h8000_0000, 32'h0000_001F, ALU_SRA,  32'hFFFF_FFFF);  // most negative >> 31
        check(32'h7000_0000, 32'h0000_0004, ALU_SRA,  32'h0700_0000);  // positive input: same as SRL
        check(32'h8000_0000, 32'h0000_0021, ALU_SRA,  32'hC000_0000);  // shift amount 33 -> 1
        check(32'h7FFF_FFFF, 32'h0000_001F, ALU_SRA,  32'h0000_0000);  // positive >> 31: zero-fill

        // SLT
        check(32'h0000_0001, 32'h0000_0002, ALU_SLT,  32'h0000_0001);  // plain positive less-than
        check(32'h8000_0000, 32'h7FFF_FFFF, ALU_SLT,  32'h0000_0001);  // most negative vs largest positive
        check(32'h0000_0000, 32'hFFFF_FFFF, ALU_SLT,  32'h0000_0000);  // 0 vs -1
        check(32'hFFFF_FFFF, 32'hFFFF_FFFF, ALU_SLT,  32'h0000_0000);  // equal

        // SLTU
        check(32'h8000_0000, 32'h7FFF_FFFF, ALU_SLTU, 32'h0000_0000);  // same as SLT row, unsigned
        check(32'h0000_0000, 32'hFFFF_FFFF, ALU_SLTU, 32'h0000_0001);  // 0 vs largest unsigned
        check(32'hFFFF_FFFF, 32'hFFFF_FFFF, ALU_SLTU, 32'h0000_0000);  // equal

        // XOR / OR / AND
        check(32'hF0F0_F0F0, 32'hFF00_FF00, ALU_XOR,  32'h0FF0_0FF0);  // pattern
        check(32'hF0F0_F0F0, 32'hFF00_FF00, ALU_OR,   32'hFFF0_FFF0);  // pattern
        check(32'hF0F0_F0F0, 32'hFF00_FF00, ALU_AND,  32'hF000_F000);  // pattern
        check(32'h8000_0000, 32'hFFFF_FFFF, ALU_XOR,  32'h7FFF_FFFF);  // high bit
        check(32'h8000_0000, 32'hFFFF_FFFF, ALU_OR,   32'hFFFF_FFFF);  // high bit
        check(32'h8000_0000, 32'hFFFF_FFFF, ALU_AND,  32'h8000_0000);  // high bit

        // Unused code
        check(32'h1234_5678, 32'h9ABC_DEF0, 4'b1111,  32'h0000_0000);  // unused: outputs 0

        if (errors == 0)
            $display("PASS: all %0d tests passed", tests);
        else
            $fatal(1, "FAILED: %0d of %0d tests failed", errors, tests);
        $finish;
    end

endmodule
