module branch_cmp_tb;

    // Signals connected to the module under test
    logic [31:0] a, b;
    logic        eq, lt, ltu;

    // Counters for the summary at the end
    int tests  = 0;
    int errors = 0;

    // The device under test (DUT)
    branch_cmp dut (
        .a  (a),
        .b  (b),
        .eq (eq),
        .lt (lt),
        .ltu(ltu)
    );

    // One test case: apply inputs, wait, compare against expected values
    task automatic check(
        input logic [31:0] in_a,
        input logic [31:0] in_b,
        input logic        exp_eq,
        input logic        exp_lt,
        input logic        exp_ltu
    );
        a = in_a;
        b = in_b;
        #1;  // let the combinational logic settle
        tests++;
        if (eq !== exp_eq || lt !== exp_lt || ltu !== exp_ltu) begin
            errors++;
            $display("FAIL: a=%h b=%h | got eq=%b lt=%b ltu=%b | expected eq=%b lt=%b ltu=%b",
                     in_a, in_b, eq, lt, ltu, exp_eq, exp_lt, exp_ltu);
        end
    endtask

    initial begin
        // Test cases from docs/test-plan.md: one check() per row
        //        a             b             eq lt ltu
        check(32'h0000_0002, 32'h0000_0002, 1, 0, 0);  // equal, positive

        // TODO: add the other 9 rows from your table
        check(32'h0000_0002, 32'h0000_0003, 0, 1, 1);  // a < b, both positive
        check(32'h0000_0003, 32'h0000_0002, 0, 0, 0);  // a > b, both positive
        check(32'h0000_0002, 32'hFFFF_FFFE, 0, 0, 1);  // 2 vs -2: signs differ
        check(32'h0000_0001, 32'hFFFF_FFFF, 0, 0, 1);  // 1 vs -1: signs differ
        check(32'hFFFF_FFFF, 32'hFFFF_FFFF, 1, 0, 0);  // equal, negative
        check(32'hFFFF_FFFF, 32'h0000_0000, 0, 1, 0);  // -1 vs 0
        check(32'h7FFF_FFFF, 32'h8000_0000, 0, 0, 1);  // largest positive vs most negative
        check(32'h8000_0000, 32'h7FFF_FFFF, 0, 1, 0);  // same, reversed
        check(32'h0000_0000, 32'h0000_0000, 1, 0, 0);  // both zero
        // Summary
        if (errors == 0)
            $display("PASS: all %0d tests passed", tests);
        else
            $fatal(1, "FAILED: %0d of %0d tests failed", errors, tests);
        $finish;
    end

endmodule
