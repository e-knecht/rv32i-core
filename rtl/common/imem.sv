module imem #(
    parameter int SIZE_BYTES = 4096,
    parameter int ADDR_BITS = $clog2(SIZE_BYTES / 4),
    parameter string PROGRAM = ""
) (
    input logic [ADDR_BITS-1:0]  instr_addr,
    output logic [31:0]          instr
);

    logic [31:0] mem [SIZE_BYTES / 4];

    initial begin
        for(int i = 0; i < SIZE_BYTES / 4; ++i) begin
            mem[i] = '0;
        end
        if(PROGRAM == "") begin
            $fatal(1, "imem: no PROGRAM given");
        end
        else begin
            $readmemh(PROGRAM, mem);
        end
      end

    assign instr = mem[instr_addr];

endmodule
