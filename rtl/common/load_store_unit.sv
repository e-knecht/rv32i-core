module load_store_unit (
    input logic [1:0]   byte_addr,      // byte offset for word block
    input logic         mem_write,
    input logic         mem_unsigned,   // 0 needs sign extension, 1 gets extended by 0s
    input logic [1:0]   mem_size,       // 00, 01, or 10 for byte, halfword, or word
    input logic [31:0]  reg_data,       // data from register file set to be stored in dmem (STORE)
    input logic [31:0]  dmem_data,      // data from dmem set to be stored in register file (LOAD)
    input logic [1:0]   result_src,     // from control unit, 01 when instruction is a load to check for misaligned accesses on loads
    output logic [3:0]  byte_en,
    output logic [31:0] write_data,
    output logic [31:0] read_data,
    output logic        misaligned
);

    import rv32i_pkg::*;

    logic [31:0] shifted;
    assign shifted = dmem_data >> {byte_addr, 3'b000};

    always_comb begin
        byte_en = '0;
        write_data = '0;
        read_data = '0;
        misaligned = '0;
        case(mem_size)
            BYTE: begin
                byte_en = 4'b0001 << byte_addr;
                write_data = {4{reg_data[7:0]}};
                read_data = (mem_unsigned == 1'b1) ? {24'b0, shifted[7:0]} : {{24{shifted[7]}}, shifted[7:0]};
            end
            HALF_WORD: begin
                byte_en = 4'b0011 << byte_addr;
                write_data = {2{reg_data[15:0]}};
                read_data = (mem_unsigned == 1'b1) ? {16'b0, shifted[15:0]} : {{16{shifted[15]}}, shifted[15:0]};
            end
            WORD: begin
                byte_en = 4'b1111;
                write_data = reg_data[31:0];
                read_data = shifted[31:0];
            end
            default: ;
        endcase

        if (result_src == 2'b01 || mem_write == 1'b1) begin
            case(mem_size)
                HALF_WORD: begin
                    if(byte_addr == 2'b01 || byte_addr == 2'b11) begin
                        misaligned = 1'b1;
                        byte_en = 4'b0000;
                    end
                end
                WORD: begin
                    if(byte_addr != 2'b00) begin
                        misaligned = 1'b1;
                        byte_en = 4'b0000;
                    end
                end
                default: ;
            endcase
        end
        if(mem_write == 1'b0) begin
            byte_en = 4'b0000;
        end
    end

endmodule
