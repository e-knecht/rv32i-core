module control (
    input logic  [6:0]  opcode,
    input logic  [2:0]  funct3,
    input logic  [11:0] funct12,
    output logic [2:0]  imm_sel,
    output logic [1:0]  alu_src_a,
    output logic        alu_src_b,
    output logic [3:0]  alu_control,
    output logic        mem_write,
    output logic [1:0]  result_src,
    output logic        reg_write,
    output logic        branch,
    output logic        jal,
    output logic        jalr,
    output logic        halt,
    output logic        illegal,
    output logic        mem_unsigned,
    output logic [1:0]  mem_size
);

    import rv32i_pkg::*;

    logic [6:0] funct7;
    assign funct7 = funct12[11:5];
    logic bit30;
    assign bit30 = funct12[10];

    always_comb begin

        imm_sel = '0;
        alu_src_a = '0;
        alu_src_b = '0;
        alu_control = '0;
        mem_write = '0;
        result_src = '0;
        reg_write = '0;
        branch = '0;
        jal = '0;
        jalr = '0;
        halt = '0;
        illegal = '1;
        mem_unsigned = '0;
        mem_size = '0;

        case(opcode)
            OP_R: begin
                alu_control = {bit30, funct3};
                reg_write = 1'b1;
                if(funct3 == 3'b000 || funct3 == 3'b101) begin
                    if(funct7 == 7'b0100000) begin
                        illegal = 1'b0;
                    end
                end
                if(funct7 == 7'b0000000) begin
                    illegal = 1'b0;
                end
            end
            OP_I: begin
                imm_sel = IMM_I;
                alu_src_b = 1'b1;
                reg_write = 1'b1;
                if(funct3 == 3'b001) begin
                    if(funct7 == 7'b0000000) begin
                        alu_control = {bit30, funct3};
                        illegal = 1'b0;
                    end
                end
                if(funct3 == 3'b101) begin
                    if(funct7 == 7'b0000000 || funct7 == 7'b0100000) begin
                        alu_control = {bit30, funct3};
                        illegal = 1'b0;
                    end
                end
                if(funct3 != 3'b001 && funct3 != 3'b101) begin
                    alu_control = {1'b0, funct3};
                    illegal = 1'b0;
                end
            end
            OP_LOAD:  begin
                imm_sel = IMM_I;
                alu_src_b = 1'b1;
                alu_control = ALU_ADD;
                result_src = 2'b01;
                reg_write = 1'b1;
                mem_unsigned = funct3[2];
                mem_size = funct3[1:0];
                if(funct3 == 3'b000 || funct3 == 3'b001 || funct3 == 3'b010 || funct3 == 3'b100 || funct3 == 3'b101) begin
                    illegal = 1'b0;
                end
            end
            OP_STORE: begin
                imm_sel = IMM_S;
                alu_src_b = 1'b1;
                alu_control = ALU_ADD;
                mem_write = 1'b1;
                mem_size = funct3[1:0];
                if(funct3 == 3'b000 || funct3 == 3'b001 || funct3 == 3'b010) begin
                    illegal = 1'b0;
                end
            end
            OP_BRANCH: begin
                imm_sel = IMM_B;
                branch = 1'b1;
                if(funct3 != 3'b010 && funct3 != 3'b011) begin
                    illegal = 1'b0;
                end
            end
            OP_JAL: begin
                imm_sel = IMM_J;
                result_src = 2'b10;
                reg_write = 1'b1;
                jal = 1'b1;
                illegal = 1'b0;
            end
            OP_JALR: begin
                imm_sel = IMM_I;
                alu_src_b = 1'b1;
                result_src = 2'b10;
                reg_write = 1'b1;
                jalr = 1'b1;
                if(funct3 == 3'b000) begin
                    illegal = 1'b0;
                end
            end
            OP_LUI: begin
                imm_sel = IMM_U;
                alu_src_a = 2'b10;
                alu_src_b = 1'b1;
                reg_write = 1'b1;
                illegal = 1'b0;
            end
            OP_AUIPC: begin
                imm_sel = IMM_U;
                alu_src_a = 2'b01;
                alu_src_b = 1'b1;
                reg_write = 1'b1;
                illegal = 1'b0;
            end
            OP_FENCE: begin
                if(funct3 == 3'b000) begin
                    illegal = 1'b0;
                end
            end
            OP_ECALL_EBREAK: begin
                if(funct3 == 3'b000 && (funct12 == 12'b000000000000 || funct12 == 12'b000000000001)) begin
                    halt = 1'b1;
                    illegal = 1'b0;
                end
            end
            default: ;      // unknown opcode: stays Illegal from the defaults
        endcase
        if(illegal == 1'b1) begin
            mem_write = 1'b0;
            reg_write = 1'b0;
            branch = 1'b0;
            jal = 1'b0;
            jalr = 1'b0;
            halt = 1'b0;
        end
    end

endmodule
