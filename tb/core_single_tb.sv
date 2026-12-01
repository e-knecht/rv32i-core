module core_single_tb;

    localparam int MAX_CYCLES = 1000;   // fail if the program runs longer than this

    logic clk = 0;
    always #5 clk <= ~clk;

    logic reset;
    logic halt, illegal, misaligned;

    int cycles = 0;

    string filename;
    string dataname;

    // TODO: instantiate core_single as "dut", setting its PROGRAM parameter
    //       to your hex file, and connect all five ports
    core_single dut(
        .clk (clk),
        .reset (reset),
        .halt (halt),
        .illegal (illegal),
        .misaligned (misaligned)
    );

    task automatic tick();
        @(posedge clk);
        #1;
    endtask

    initial begin
        // ---- Reset ----
        // TODO: hold reset high for 2 clock edges, then release it.
        //       (Remember the "change inputs a moment after the edge" pattern from tick().)
        reset = 1'b1;
        tick();
        if($value$plusargs("PROGRAM=%s", filename)) begin
            $readmemh(filename, dut.u_imem.mem);
        end
        else begin
            $fatal(1, "No program given. Run : ./build/core_single/Vcore_single_tb +PROGRAM=sw/<filename>.hex");
        end
        if($value$plusargs("DATA=%s", dataname)) begin
            $readmemh(dataname, dut.u_dmem.mem);
        end
        tick();
        reset = 1'b0;

        // ---- Run ----
        // TODO: loop, one clock edge per iteration, until halt, illegal, or misaligned
        //       is 1, or cycles reaches MAX_CYCLES. Count cycles as you go.
        //       Check the stop signals a moment AFTER each edge.
        for(int i = 1; i <= MAX_CYCLES; ++i) begin
            cycles++;
            if(halt == 1'b1 || illegal == 1'b1 || misaligned == 1'b1) begin
                break;
            end
            tick();
        end

        // ---- Result ----
        // TODO: decide what happened, in this order, and report it:
        //   - illegal    -> fail, print the PC and the instruction that caused it
        //   - misaligned -> fail, print the PC
        //   - timeout    -> fail, print the PC
        //   - halt       -> pass if x3 == 1, otherwise fail and print x3's value
        //   Use $display for a pass and $fatal(1, ...) for any failure.
        //   (Read x3 and the PC with hierarchical paths through dut.)
        if(illegal == 1'b1) begin
            $fatal(1, "FAIL: illegal | PC = %h FAILED INSTRUCTION = %h", dut.u_next_pc.curr_pc, dut.u_imem.instr);
        end
        else if(misaligned == 1'b1) begin
            $fatal(1, "FAIL: misaligned | PC = %h", dut.u_next_pc.curr_pc);
        end
        else if(halt == 1'b1) begin
            if(dut.u_regfile.regs[3] == 32'h0000_0001) begin
                $display("PASS");
            end
            else begin
                $fatal(1, "FAIL: X3 = %h", dut.u_regfile.regs[3]);
            end
        end
        else begin
            $fatal(1, "FAIL: timeout | PC = %h", dut.u_next_pc.curr_pc);
        end
        $finish;
    end

endmodule
