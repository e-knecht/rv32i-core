module control_tb;
    import rv32i_pkg::*;

    // TODO: signals for the DUT's inputs and outputs
    // TODO: a 32-bit instr signal, sliced into the DUT's opcode, funct3, funct12 inputs
    /* verilator lint_off UNUSEDSIGNAL */
    logic [31:0] instr;
    logic [2:0]  imm_sel;
    logic [1:0]  alu_src_a;
    logic        alu_src_b;
    logic [3:0]  alu_control;
    logic        mem_write;
    logic [1:0]  result_src;
    logic        reg_write;
    logic        branch;
    logic        jal;
    logic        jalr;
    logic        halt;
    logic        illegal;
    logic        mem_unsigned;
    logic [1:0]  mem_size;
    /* verilator lint_on UNUSEDSIGNAL */
    int tests  = 0;
    int errors = 0;

    // TODO: DUT instance
    control dut (
        .opcode(instr[6:0]),
        .funct3(instr[14:12]),
        .funct12(instr[31:20]),
        .imm_sel(imm_sel),
        .alu_src_a(alu_src_a),
        .alu_src_b(alu_src_b),
        .alu_control(alu_control),
        .mem_write(mem_write),
        .result_src(result_src),
        .reg_write(reg_write),
        .branch(branch),
        .jal(jal),
        .jalr(jalr),
        .halt(halt),
        .illegal(illegal),
        .mem_unsigned(mem_unsigned),
        .mem_size(mem_size)
    );

    // TODO: a 22-bit signal that concatenates all outputs, in port order
    logic [21:0] actual_ctrl;
    assign actual_ctrl = {imm_sel, alu_src_a, alu_src_b, alu_control, mem_write, result_src, reg_write, branch, jal, jalr, halt, illegal, mem_unsigned, mem_size};
    // TODO: mask constants (one per group that needs a different mask)
    /* verilator lint_off UNUSEDPARAM */
    localparam logic [21:0] MASK_R = 22'b000_11_1_1111_1_11_1_1_1_1_1_1_0_00;
    localparam logic [21:0] MASK_I_JALR_LUI_AUIPC = 22'b111_11_1_1111_1_11_1_1_1_1_1_1_0_00;
    localparam logic [21:0] MASK_LOAD = 22'b111_11_1_1111_1_11_1_1_1_1_1_1_1_11;
    localparam logic [21:0] MASK_STORE = 22'b111_11_1_1111_1_00_1_1_1_1_1_1_0_11;
    localparam logic [21:0] MASK_BRANCH = 22'b111_00_0_0000_1_00_1_1_1_1_1_1_0_00;
    localparam logic [21:0] MASK_JAL = 22'b111_00_0_0000_1_11_1_1_1_1_1_1_0_00;
    localparam logic [21:0] MASK_FENCE_EC_EB = 22'b000_00_0_0000_1_00_1_1_1_1_1_1_0_00;
    localparam logic [21:0] MASK_ILLEGAL = 22'b000_00_0_0000_1_00_1_1_1_1_1_1_0_00;
    /* verilator lint_on UNUSEDPARAM */
    // TODO: check task: inputs are a label, an instruction, an expected vector, and a mask.
    //       Drive instr, wait #1, compare (actual & mask) against (expected & mask),
    //       and print a useful message on failure.
    task automatic check(
        input string       label,
        input logic [31:0] in_instr,
        input logic [21:0] care_mask,
        input logic [21:0] exp_ctrl
    );

        instr = in_instr;
        #1;
        tests++;
        if((actual_ctrl & care_mask) !== (exp_ctrl & care_mask)) begin
            errors++;
            $display("FAIL [%s]: instr=%h | got ctrl=%b | exp ctrl=%b",
                    label, in_instr, actual_ctrl, exp_ctrl);
            $display("diff = %b", (actual_ctrl ^ exp_ctrl) & care_mask);
        end
    endtask

    initial begin
        // TODO: test cases
        check("add x16, x23, x29", 32'h01DB_8833, MASK_R, 22'b000_00_0_0000_0_00_1_0_0_0_0_0_0_00);
        check("sub x31, x18, x5", 32'h4059_0FB3, MASK_R, 22'b000_00_0_1000_0_00_1_0_0_0_0_0_0_00);
        check("ILL R sub-funct7 with sll", 32'h40D493B3, MASK_ILLEGAL, 22'b000_00_0_0000_0_00_0_0_0_0_0_1_0_00);
        check("addi x4, x30, 16", 32'h010F_0213, MASK_I_JALR_LUI_AUIPC, 22'b000_00_1_0000_0_00_1_0_0_0_0_0_0_00);
        check("addi x6, x13, -234", 32'hF166_8313, MASK_I_JALR_LUI_AUIPC, 22'b000_00_1_0000_0_00_1_0_0_0_0_0_0_00);
        check("srai x8, x18, 4", 32'h4049_5413, MASK_I_JALR_LUI_AUIPC, 22'b000_00_1_1101_0_00_1_0_0_0_0_0_0_00);
        check("ILL slli funct7=0100000", 32'h41d49393, MASK_ILLEGAL, 22'b000_00_0_0000_0_00_0_0_0_0_0_1_0_00);
        check("lw x18, 2040(x1)", 32'h7F80_A903, MASK_LOAD, 22'b000_00_1_0000_0_01_1_0_0_0_0_0_0_10);
        check("lbu x20, -12(x2)", 32'hFF41_4A03, MASK_LOAD, 22'b000_00_1_0000_0_01_1_0_0_0_0_0_1_00);
        check("ILL load funct3=011", 32'h7F80_B903, MASK_ILLEGAL, 22'b000_00_0_0000_0_00_0_0_0_0_0_1_0_00);
        check("sw x6, 8(x2)", 32'h0061_2423, MASK_STORE, 22'b001_00_1_0000_1_00_0_0_0_0_0_0_0_10);
        check("ILL store funct3 = 011", 32'h0061_3423, MASK_ILLEGAL, 22'b000_00_0_0000_0_00_0_0_0_0_0_1_0_00);
        check("beq x3, x9, 1004", 32'h3E91_8663, MASK_BRANCH, 22'b010_00_0_0000_0_00_0_1_0_0_0_0_0_00);
        check("ILL branch funct3=010", 32'h0091_A463, MASK_ILLEGAL, 22'b000_00_0_0000_0_00_0_0_0_0_0_1_0_00);
        check("jal x4, 1208", 32'h4B80_026F, MASK_JAL, 22'b100_00_0_0000_0_10_1_0_1_0_0_0_0_00);
        check("jalr x5, 426(x9)", 32'h1AA4_82E7, MASK_I_JALR_LUI_AUIPC, 22'b000_00_1_0000_0_10_1_0_0_1_0_0_0_00);
        check("ILL jalr funct3=001", 32'h1AA4_92E7, MASK_ILLEGAL, 22'b000_00_0_0000_0_00_0_0_0_0_0_1_0_00);
        check("lui x29, 227", 32'h000E_3EB7, MASK_I_JALR_LUI_AUIPC, 22'b011_10_1_0000_0_00_1_0_0_0_0_0_0_00);
        check("auipc x30, 28", 32'h0001_CF17, MASK_I_JALR_LUI_AUIPC, 22'b011_01_1_0000_0_00_1_0_0_0_0_0_0_00);
        check("fence", 32'h0FF0_000F, MASK_FENCE_EC_EB, 22'b000_00_0_0000_0_00_0_0_0_0_0_0_0_00);
        check("ILL fence funct3=001", 32'h0FF0_100F, MASK_ILLEGAL, 22'b000_00_0_0000_0_00_0_0_0_0_0_1_0_00);
        check("ecall", 32'h0000_0073, MASK_FENCE_EC_EB, 22'b000_00_0_0000_0_00_0_0_0_0_1_0_0_00);
        check("ILL system funct12=2", 32'h0020_0073, MASK_ILLEGAL, 22'b000_00_0_0000_0_00_0_0_0_0_0_1_0_00);
        check("ebreak", 32'h0010_0073, MASK_FENCE_EC_EB, 22'b000_00_0_0000_0_00_0_0_0_0_1_0_0_00);
        check("ILL unknown opcode 0000000", 32'h7654_3200, MASK_ILLEGAL, 22'b000_00_0_0000_0_00_0_0_0_0_0_1_0_00);

        if (errors == 0)
            $display("PASS: all %0d tests passed", tests);
        else
            $fatal(1, "FAILED: %0d of %0d tests failed", errors, tests);
        $finish;
    end

endmodule
