module regfile (
    input logic         clk,
    input logic [4:0]   rs1,        // read address 1
    input logic [4:0]   rs2,        // read address 2
    input logic [4:0]   rd,         // write address
    input logic [31:0]  wd,         // write data
    input logic         reg_write,  // write enable
    output logic [31:0] rd1,        // read data 1
    output logic [31:0] rd2         // read data 2
);

    logic [31:0] regs [32];

    always_ff @(posedge clk) begin
        if(reg_write) regs[rd] <= wd;
    end

    assign rd1 = (rs1 == 5'd0) ? '0 : regs[rs1];
    assign rd2 = (rs2 == 5'd0) ? '0 : regs[rs2];

endmodule
