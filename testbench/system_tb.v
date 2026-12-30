`timescale 1ns / 1ps

module system_tb;

    // Signals Declaration
	 
    reg         clk_fast;    // 100MHz clock
    reg         clk_slow;    // 10MHz clock
    reg         rst_n;       // Asynchronous reset
    reg         valid_in;    // Data valid flag
    reg  [15:0] data_in;     // Input data to FIR (assuming 16-bit based on UART size)
    
    wire        tx_serial;   // UART output

    // portmap the UUT
	 
    system_top system_top (
        .clk_fast(clk_fast),
        .clk_slow(clk_slow),
        .rst_n(rst_n),
        .valid_in(valid_in),
        .data_in(data_in),
        .tx_serial(tx_serial)
    );

    // 1. Clocks Generation (As required: 100MHz and 10MHz)
	 
    // clk_fast: 100MHz -> Period = 10ns -> Toggle every 5ns
    initial begin
        clk_fast = 0;
        forever #5 clk_fast = ~clk_fast;
    end

    // clk_slow: 10MHz -> Period = 100ns -> Toggle every 50ns
    // Added a small initial delay (#3) to make clocks truly asynchronous
    initial begin
        clk_slow = 0;
        #3;
        forever #50 clk_slow = ~clk_slow;
    end

    // 2. VCD Dump Generation (As required by Professor's slide)
	 
    initial begin
        $dumpfile("simulation_dump.vcd"); // The file will be in the work dir
        $dumpvars(0, system_top);          // Dump everything from system_tb downwards
    end

    // 3. Test Scenario (Burst -> Wait -> Burst)

    initial begin
        // Initialize Inputs
        rst_n    = 1'b0;
        valid_in = 1'b0;
        data_in  = 16'd0;

        // Apply reset
        #100;
        rst_n = 1'b1;
        #100;

        // --- Phase 1: First Data Burst ---
        $display("[%0t] Starting Phase 1: First Data Burst", $time);
        @(posedge clk_fast);
        valid_in <= 1'b1; data_in <= 16'hAAAA; @(posedge clk_fast);
        valid_in <= 1'b1; data_in <= 16'h5555; @(posedge clk_fast);
        valid_in <= 1'b1; data_in <= 16'h1234; @(posedge clk_fast);
        valid_in <= 1'b0; data_in <= 16'h0000;

        // --- Phase 2: Wait (Forcing Clock Gating) ---
        $display("[%0t] Starting Phase 2: Prolonged Wait (Entering Sleep)", $time);
        // Wait enough cycles for the Power Controller to count to 10 and disable FIR clock
        #500; 

        // --- Phase 3: Second Data Burst (Wake up) ---
        $display("[%0t] Starting Phase 3: Second Data Burst (Wake up)", $time);
        @(posedge clk_fast);
        valid_in <= 1'b1; data_in <= 16'hDEAD; @(posedge clk_fast);
        valid_in <= 1'b1; data_in <= 16'hBEEF; @(posedge clk_fast);
        valid_in <= 1'b0; data_in <= 16'h0000;

        // --- Phase 4: Wait for UART to finish transmitting ---
        $display("[%0t] Waiting for UART transmission at 9600 Baud...", $time);
        // UART at 9600 baud is extremely slow compared to 100MHz clock.
        // 1 bit = ~104us. We wait 5 milliseconds to let the data exit the serial line.
        #5000000; 

        $display("[%0t] Simulation Finished.", $time);
        $finish;
    end

endmodule