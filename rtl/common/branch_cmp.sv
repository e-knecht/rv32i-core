module branch_cmp (
    input logic [31:0] a,       //rs1
    input logic [31:0] b,       //rs2
    output logic       eq,      // a == b
    output logic       lt,      // a < b, signed
    output logic       ltu      // a < b, unsigned
);

    assign eq = (a == b);
    assign lt = ($signed(a) < $signed(b));
    assign ltu = (a < b);

endmodule
