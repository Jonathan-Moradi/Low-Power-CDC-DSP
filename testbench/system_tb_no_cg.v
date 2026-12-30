`timescale 1ns / 1ps

module system_tb_no_cg;

    // ---------------------------------------------------------
    // Testbench signals
    // ---------------------------------------------------------
    reg         clk_fast;
    reg         clk_slow;
    reg         rst_n;
    reg         valid_in;
    reg  [7:0]  data_in;

    wire        tx_serial;

    // ---------------------------------------------------------
    // Device under test
    // ---------------------------------------------------------
    system_top_no_cg system_top_no_cg (
        .clk_fast  (clk_fast),
        .clk_slow  (clk_slow),
        .rst_n     (rst_n),
        .data_in   (data_in),
        .valid_in  (valid_in),
        .tx_serial (tx_serial)
    );

    // ---------------------------------------------------------
    // 100 MHz clock
    //
    // Period = 10 ns
    // Clock changes every 5 ns
    // ---------------------------------------------------------
    initial begin
        clk_fast = 1'b0;

        forever begin
            #5 clk_fast = ~clk_fast;
        end
    end

    // ---------------------------------------------------------
    // 10 MHz clock
    //
    // Period = 100 ns
    // Clock changes every 50 ns
    //
    // The initial 3 ns offset prevents the two clock edges
    // from always occurring at exactly the same time.
    // ---------------------------------------------------------
    initial begin
        clk_slow = 1'b0;

        #3;

        forever begin
            #50 clk_slow = ~clk_slow;
        end
    end

    // ---------------------------------------------------------
    // Test sequence
    // ---------------------------------------------------------
    initial begin

        // Initial values
        rst_n    = 1'b0;
        valid_in = 1'b0;
        data_in  = 8'h00;

        // -----------------------------------------------------
        // Reset
        // -----------------------------------------------------
        #100;

        rst_n = 1'b1;

        // Allow reset synchronizers to release
        #100;

        // -----------------------------------------------------
        // Phase 1: first data burst
        // -----------------------------------------------------
        $display(
            "[%0t] Starting Phase 1: First Data Burst",
            $time
        );

        // Change inputs on the falling clock edge.
        // The FIR will safely read them on the next rising edge.

        @(negedge clk_fast);

        valid_in = 1'b1;
        data_in  = 8'hAA;

        @(negedge clk_fast);

        valid_in = 1'b1;
        data_in  = 8'h55;

        @(negedge clk_fast);

        valid_in = 1'b1;
        data_in  = 8'h34;

        @(negedge clk_fast);

        valid_in = 1'b0;
        data_in  = 8'h00;

        // -----------------------------------------------------
        // Phase 2: idle interval
        // -----------------------------------------------------
        $display(
            "[%0t] Starting Phase 2: Idle Interval",
            $time
        );

        #500;

        // -----------------------------------------------------
        // Phase 3: second data burst
        // -----------------------------------------------------
        $display(
            "[%0t] Starting Phase 3: Second Data Burst",
            $time
        );

        @(negedge clk_fast);

        valid_in = 1'b1;
        data_in  = 8'hAD;

        @(negedge clk_fast);

        valid_in = 1'b1;
        data_in  = 8'hEF;

        @(negedge clk_fast);

        valid_in = 1'b0;
        data_in  = 8'h00;

        // -----------------------------------------------------
        // Phase 4: allow UART transmission activity
        // -----------------------------------------------------
        $display(
            "[%0t] Waiting for UART transmission...",
            $time
        );

        #5000000;

        $display(
            "[%0t] Simulation Finished.",
            $time
        );

        $finish;
    end

endmodule