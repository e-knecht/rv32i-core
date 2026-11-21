module regfile_tb;

    logic        clk = 0;
    logic [4:0]  rs1, rs2, rd;
    logic [31:0] wd;
    logic        reg_write;
    logic [31:0] rd1, rd2;

    int tests  = 0;
    int errors = 0;

    regfile dut (
        .clk      (clk),
        .rs1      (rs1),
        .rs2      (rs2),
        .rd       (rd),
        .wd       (wd),
        .reg_write(reg_write),
        .rd1      (rd1),
        .rd2      (rd2)
    );

    // Clock generator: flips every 5 time units, so one full cycle = 10
    always #5 clk <= ~clk;

    // Set up the write port (takes effect on the next rising edge)
    task automatic set_write(input logic we, input logic [4:0] addr, input logic [31:0] data);
        reg_write = we;
        rd        = addr;
        wd        = data;
    endtask

    // Set the read addresses (reads are combinational, so results appear right away)
    task automatic set_read(input logic [4:0] a1, input logic [4:0] a2);
        rs1 = a1;
        rs2 = a2;
    endtask

    // Wait for a rising clock edge, then a little longer so everything settles
    task automatic tick();
        @(posedge clk);
        #1;
    endtask

    // Compare both read ports against expected values
    task automatic check(input string label, input logic [31:0] exp1, input logic [31:0] exp2);
        #1;
        tests++;
        if (rd1 !== exp1 || rd2 !== exp2) begin
            errors++;
            $display("FAIL [%s]: rs1=x%0d rs2=x%0d | got rd1=%h rd2=%h | expected rd1=%h rd2=%h",
                     label, rs1, rs2, rd1, rd2, exp1, exp2);
        end
    endtask

    initial begin
        logic [31:0] exp;
        set_write(0, 0, 0);
        set_read(0, 0);

        // ---- Setup: write xN = 0x1000_0000 + N for every register ----
        for (int n = 0; n < 32; n++) begin
            set_write(1, n[4:0], 32'h1000_0000 + n);
            tick();
        end
        set_write(0, 0, 0);

        // Read every register back (x0 must read 0)
        for (int n = 0; n < 32; n++) begin
            set_read(n[4:0], n[4:0]);
            exp = (n == 0) ? 32'h0 : 32'h1000_0000 + n;
            check($sformatf("setup x%0d", n), exp, exp);
        end

        // ---- Step 1: read during write ----
        set_write(1, 5'd5, 32'hDEAD_BEEF);
        set_read(5'd5, 5'd1);
        check("1a before edge", 32'h1000_0005, 32'h1000_0001);
        tick();
        set_write(0, 0, 0);
        check("1b after edge",  32'hDEAD_BEEF, 32'h1000_0001);

        // ---- Step 2: RegWrite = 0 must not write ----
        set_write(0, 5'd3, 32'hBAD0_0003);
        tick();
        set_read(5'd0, 5'd3);
        check("2 reg_write=0", 32'h0000_0000, 32'h1000_0003);

        // ---- Step 3: same register on both ports ----
        set_write(1, 5'd4, 32'h4444_4444);
        tick();
        set_write(0, 0, 0);
        set_read(5'd4, 5'd4);
        check("3 same reg both ports", 32'h4444_4444, 32'h4444_4444);

        // ---- Step 4: write to x0 is ignored ----
        set_write(1, 5'd0, 32'hFFFF_FFFF);
        tick();
        set_write(0, 0, 0);
        set_read(5'd0, 5'd7);
        check("4 write x0 ignored", 32'h0000_0000, 32'h1000_0007);

        // ---- Summary ----
        if (errors == 0)
            $display("PASS: all %0d tests passed", tests);
        else
            $fatal(1, "FAILED: %0d of %0d tests failed", errors, tests);
        $finish;
    end

endmodule
