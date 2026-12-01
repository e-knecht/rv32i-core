module branch_cmp (
    input logic [31:0] a,       //rs1
    input logic [31:0] b,       //rs2
    input logic [2:0]  funct3,
    output logic       eq,      // a == b
    output logic       lt,      // a < b, signed
    output logic       ltu,     // a < b, unsigned
    output logic       taken    // whether the branch is taken
);

    assign eq = (a == b);
    assign lt = ($signed(a) < $signed(b));
    assign ltu = (a < b);

    logic cond;
    assign cond = funct3[2] ? (funct3[1] ? ltu : lt) : eq;  // checks what the branch condition is
    assign taken = cond ^ funct3[0];  // x ^ 1 = !x, does the inverting for ne, ge, geu

endmodule
