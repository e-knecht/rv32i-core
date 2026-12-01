module next_pc (
    input logic         clk,
    input logic         reset,
    input logic [31:0]  imm,
    input logic         taken,
    input logic         branch,
    input logic         jal,
    input logic         jalr,
    input logic [30:0]  alu_result, // only need alu_result [31:1] because bit0 is set to 0
    output logic [31:0] curr_pc,
    output logic [31:0] pc_4
);

    logic [31:0] pc_imm;
    assign pc_imm = curr_pc + imm;

    assign pc_4 = curr_pc + 4;

    logic [31:0] pc_next;
    assign pc_next = jalr ? {alu_result, 1'b0} : (((branch && taken) || jal) ? pc_imm : pc_4);

    always_ff @(posedge clk) begin
        if(reset == 1'b1) begin
            curr_pc <= '0;
        end
        else begin
            curr_pc <= pc_next;
        end
    end

endmodule
