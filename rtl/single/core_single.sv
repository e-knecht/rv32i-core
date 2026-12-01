module core_single #(
    parameter string PROGRAM = ""
) (
    input logic  clk,
    input logic  reset,
    output logic halt,
    output logic illegal,
    output logic misaligned
);

    import rv32i_pkg::*;


    // FETCH
    logic [31:0] curr_pc, pc_4, instr;
    logic taken, branch,jal, jalr;

    // DECODE
    logic [31:0] rd1, rd2, imm, wd;
    logic [3:0] alu_control;
    logic [2:0] imm_sel;
    logic [1:0] alu_src_a, result_src, mem_size;
    logic alu_src_b, mem_write, reg_write, mem_unsigned;

    // EXECUTE
    logic [31:0] a, b, result;

    // MEMORY
    logic [31:0] dmem_data, write_data, read_data;
    logic [3:0] byte_en;

    // WRITE-BACK



    next_pc u_next_pc (
        .clk (clk),
        .reset (reset),
        .imm (imm),
        .taken (taken),
        .branch (branch),
        .jal (jal),
        .jalr (jalr),
        .alu_result (result[31:1]),
        .curr_pc (curr_pc),
        .pc_4 (pc_4)
    );

    imem #(.PROGRAM(PROGRAM)) u_imem (
        .instr_addr (curr_pc[11:2]),
        .instr (instr)
    );

    control u_control (
        .opcode (instr[6:0]),
        .funct3 (instr[14:12]),
        .funct12 (instr[31:20]),
        .imm_sel (imm_sel),
        .alu_src_a (alu_src_a),
        .alu_src_b (alu_src_b),
        .alu_control (alu_control),
        .mem_write (mem_write),
        .result_src (result_src),
        .reg_write (reg_write),
        .branch (branch),
        .jal (jal),
        .jalr (jalr),
        .halt (halt),
        .illegal (illegal),
        .mem_unsigned (mem_unsigned),
        .mem_size (mem_size)
    );

    assign wd = (result_src == 2'b00) ? result : ((result_src == 2'b01) ? read_data : pc_4);
    logic reg_write_final;
    assign reg_write_final = (reg_write && !misaligned);

    regfile u_regfile (
        .clk (clk),
        .rs1 (instr[19:15]),
        .rs2 (instr[24:20]),
        .rd (instr[11:7]),
        .wd (wd),
        .reg_write (reg_write_final),
        .rd1 (rd1),
        .rd2 (rd2)
    );

    imm_gen u_imm_gen (
        .instr (instr[31:7]),
        .imm_sel (imm_sel),
        .imm (imm)
    );

    assign a = (alu_src_a == 2'b00) ? rd1 : ((alu_src_a == 2'b01) ? curr_pc : '0);
    assign b = (alu_src_b == 1'b0) ? rd2 : imm;

    alu u_alu (
        .a (a),
        .b (b),
        .alu_control (alu_control),
        .result (result)
    );

    branch_cmp u_branch_cmp (
        .a (rd1),
        .b (rd2),
        .funct3 (instr[14:12]),
        /* verilator lint_off PINCONNECTEMPTY */
        .eq (),
        .lt (),
        .ltu (),
        /* verilator lint_on PINCONNECTEMPTY */
        .taken (taken)
    );

    lsu u_lsu (
        .byte_addr (result[1:0]),
        .mem_write (mem_write),
        .mem_unsigned (mem_unsigned),
        .mem_size (mem_size),
        .reg_data (rd2),
        .dmem_data (dmem_data),
        .result_src (result_src),
        .byte_en (byte_en),
        .write_data (write_data),
        .read_data (read_data),
        .misaligned (misaligned)
    );

    dmem u_dmem (
        .clk (clk),
        .data_addr (result[11:2]),
        .write_data (write_data),
        .byte_en (byte_en),
        .read_data (dmem_data)
    );



endmodule
