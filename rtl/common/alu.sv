module alu (
    input logic [31:0] a,
    input logic [31:0] b,
    input logic [3:0] alu_control,      // {bit30, funct3}
    output logic [31:0] result
);

    import rv32i_pkg::*;


    always_comb begin
        case (alu_control)
            ALU_ADD: result = a + b;
            ALU_SUB: result = a - b;
            ALU_SLL: result = a << b[4:0];
            ALU_SRL: result = a >> b[4:0];
            ALU_SRA: result = $signed(a) >>> b[4:0];
            ALU_SLT: result = {31'b0, $signed(a) < $signed(b)};
            ALU_SLTU: result = {31'b0, a < b};
            ALU_XOR: result = a ^ b;
            ALU_OR: result = a | b;
            ALU_AND: result = a & b;
            default: result = 32'h0000_0000;
        endcase
    end

endmodule
