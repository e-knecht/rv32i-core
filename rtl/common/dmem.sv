module dmem #(
    parameter int SIZE_BYTES = 4096,
    parameter int ADDR_BITS = $clog2(SIZE_BYTES / 4)
) (
    input logic                  clk,
    input logic [ADDR_BITS-1:0]  data_addr,
    input logic [31:0]           write_data,
    input logic [3:0]            byte_en,
    output logic [31:0]          read_data
);

    logic [31:0] mem [SIZE_BYTES / 4];

    always_ff @(posedge clk) begin
        if(byte_en[0] == 1'b1) begin
            mem[data_addr][7:0] <= write_data[7:0];
        end
        if(byte_en[1] == 1'b1) begin
            mem[data_addr][15:8] <= write_data[15:8];
        end
        if(byte_en[2] == 1'b1) begin
            mem[data_addr][23:16] <= write_data[23:16];
        end
        if(byte_en[3] == 1'b1) begin
            mem[data_addr][31:24] <= write_data[31:24];
        end
    end

    assign read_data = mem[data_addr];

endmodule
