module lsu_dmem_tb;
    import rv32i_pkg::*;

    logic clk = 0;
    always #5 clk <= ~clk;

    int tests  = 0;
    int errors = 0;

    // TODO: signals for every LSU input and output, plus the full 32-bit address
    logic [31:0] data_addr;
    logic        mem_write;
    logic        mem_unsigned;
    logic [1:0]  mem_size;
    logic [31:0] reg_data;
    logic [31:0] dmem_data;
    logic [1:0]  result_src;
    logic [3:0]  byte_en;
    logic [31:0] write_data;
    logic [31:0] read_data;
    logic        misaligned;

    // TODO: LSU instance
    //   byte_addr gets the low 2 bits of the address
    lsu u_lsu (
        .byte_addr (data_addr[1:0]),
        .mem_write (mem_write),
        .mem_unsigned (mem_unsigned),
        .mem_size (mem_size),
        .reg_data (reg_data),
        .dmem_data (dmem_data),
        .result_src (result_src),
        .byte_en (byte_en),
        .write_data (write_data),
        .read_data (read_data),
        .misaligned (misaligned)
    );

    // TODO: dmem instance, wired to the LSU the way the core will wire it
    //   data_addr gets which bits of the address?
    dmem u_dmem (
        .clk (clk),
        .data_addr (data_addr[11:2]),
        .write_data (write_data),
        .byte_en (byte_en),
        .read_data (dmem_data)
    );

    // TODO: tasks. Suggestions:
    //   - a store task: set inputs like the control unit would for a store,
    //     check byte_en and misaligned, then wait for a clock edge so the write happens
    //   - a load task: set inputs like the control unit would for a load,
    //     check byte_en (must be 0000), misaligned, and the load result
    //   Think about which inputs each task needs, and what each should compare.
    task automatic store(input string label, input logic [31:0] in_data_addr, input logic [31:0] in_reg_data, input logic [1:0] in_mem_size, input logic [3:0] exp_byte_en, input logic exp_misaligned);
        mem_write = 1'b1;
        mem_unsigned = 1'b0;
        result_src = 2'b00;
        data_addr = in_data_addr;
        reg_data = in_reg_data;
        mem_size = in_mem_size;
        #1;
        tests++;
        if(byte_en !== exp_byte_en || misaligned !== exp_misaligned) begin
            errors++;
            $display("FAIL [%s]: data_addr = %h, reg_data = %h, mem_size = %b | expected: byte_en = %b, misaligned = %b | got: byte_en = %b, misaligned = %b",
                    label, data_addr, reg_data, mem_size, exp_byte_en, exp_misaligned, byte_en, misaligned);
        end
        @(posedge clk); #1;
    endtask

    task automatic load(input string label, input logic [31:0] in_data_addr, input logic [1:0] in_mem_size, input logic in_mem_unsigned, input logic [31:0] exp_read_data, input logic exp_misaligned);
        mem_write = 1'b0;
        result_src = 2'b01;
        data_addr = in_data_addr;
        reg_data = 32'b00;
        mem_size = in_mem_size;
        mem_unsigned = in_mem_unsigned;
        #1;
        tests++;
        if(byte_en !== 4'b0000 || misaligned !== exp_misaligned) begin
            errors++;
            $display("FAIL [%s]: data_addr = %h, mem_size = %b, mem_unsigned = %b | expected: byte_en = %b, misaligned = %b | got: byte_en = %b, misaligned = %b",
                    label, data_addr, mem_size, mem_unsigned, 4'b0000, exp_misaligned, byte_en, misaligned);
        end
        if(exp_misaligned == 1'b0) begin
            if(read_data !== exp_read_data) begin
                errors++;
                $display("FAIL [%s]: data_addr = %h, mem_size = %b, mem_unsigned = %b | expected: read_data = %h | got: read_data = %h",
                    label, data_addr, mem_size, mem_unsigned, exp_read_data, read_data);
            end
        end
    endtask

    initial begin
        // TODO: your test steps, in order
        store("1a sw", 32'h0000_0000, 32'h1122_3344, 2'b10, 4'b1111, 1'b0);
        store("1b sw", 32'h0000_0004, 32'h1122_3344, 2'b10, 4'b1111, 1'b0);
        store("1c sw", 32'h0000_0008, 32'h80FF7F01, 2'b10, 4'b1111, 1'b0);
        load("1d lw", 32'h0000_0000, 2'b10, 1'b0, 32'h1122_3344, 1'b0);
        store("2a sb", 32'h0000_0000, 32'h0000_0010, 2'b00, 4'b0001, 1'b0);
        load("2b lw", 32'h0000_0000, 2'b10, 1'b0, 32'h1122_3310, 1'b0);
        store("2c sb", 32'h0000_0001, 32'h0000_0020, 2'b00, 4'b0010, 1'b0);
        load("2d lw", 32'h0000_0000, 2'b10, 1'b0, 32'h1122_2010, 1'b0);
        store("2e sb", 32'h0000_0002, 32'h0000_0030, 2'b00, 4'b0100, 1'b0);
        load("2f lw", 32'h0000_0000, 2'b10, 1'b0, 32'h1130_2010, 1'b0);
        store("2g sb", 32'h0000_0003, 32'h0000_0040, 2'b00, 4'b1000, 1'b0);
        load("2h lw", 32'h0000_0000, 2'b10, 1'b0, 32'h4030_2010, 1'b0);
        store("3a sh", 32'h0000_0004, 32'h0000_1234, 2'b01, 4'b0011, 1'b0);
        load("3b lw", 32'h0000_0004, 2'b10, 1'b0, 32'h1122_1234, 1'b0);
        store("3c sh", 32'h0000_0006, 32'h0000_5678, 2'b01, 4'b1100, 1'b0);
        load("3d lw", 32'h0000_0004, 2'b10, 1'b0, 32'h5678_1234, 1'b0);
        load("4a lb", 32'h0000_000A, 2'b00, 1'b0, 32'hFFFF_FFFF, 1'b0);
        load("4b lbu", 32'h0000_000A, 2'b00, 1'b1, 32'h0000_00FF, 1'b0);
        load("4c lb", 32'h0000_0008, 2'b00, 1'b0, 32'h0000_0001, 1'b0);
        load("4d lbu", 32'h0000_0008, 2'b00, 1'b1, 32'h0000_0001, 1'b0);
        load("4e lh", 32'h0000_0008, 2'b01, 1'b0, 32'h0000_7F01, 1'b0);
        load("4f lhu", 32'h0000_0008, 2'b01, 1'b1, 32'h0000_7F01, 1'b0);
        load("4g lh", 32'h0000_000A, 2'b01, 1'b0, 32'hFFFF_80FF, 1'b0);
        load("4h lhu", 32'h0000_000A, 2'b01, 1'b1, 32'h0000_80FF, 1'b0);
        load("4i lw", 32'h0000_0008, 2'b10, 1'b0, 32'h80FF7F01, 1'b0);
        store("5a sw", 32'h0000_0002, 32'h8765_4321, 2'b10, 4'b0000, 1'b1);
        load("5b lw", 32'h0000_0000, 2'b10, 1'b0, 32'h4030_2010, 1'b0);
        load("5c lw", 32'h0000_0002, 2'b10, 1'b0, 32'h0000_0000, 1'b1);
        store("5d sh", 32'h0000_0001, 32'h2244_6688, 2'b01, 4'b0000, 1'b1);
        load("5e lw", 32'h0000_0000, 2'b10, 1'b0, 32'h4030_2010, 1'b0);
        load("5f lh", 32'h0000_0001, 2'b01, 1'b0, 32'h0000_0000, 1'b1);
        load("5g lw", 32'h0000_0001, 2'b10, 1'b0, 32'h0000_0000, 1'b1);
        load("5h lh", 32'h0000_0003, 2'b01, 1'b0, 32'h0000_0000, 1'b1);

        if (errors == 0)
            $display("PASS: all %0d tests passed", tests);
        else
            $fatal(1, "FAILED: %0d of %0d tests failed", errors, tests);
        $finish;
    end

endmodule
