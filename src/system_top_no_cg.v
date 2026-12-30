module system_top_no_cg (
    input  wire       clk_fast,  // 100 MHz clock
    input  wire       clk_slow,  // 10 MHz clock
    input  wire       rst_n,     // Global asynchronous reset, active low
    input  wire [7:0] data_in,   // 8-bit FIR input
    input  wire       valid_in,  // Input-valid signal
    output wire       tx_serial  // UART serial output
);

    // ---------------------------------------------------------
    // 1. Reset synchronizers
    // ---------------------------------------------------------
    reg rst_n_fast_m;
    reg rst_n_fast_sync;

    reg rst_n_slow_m;
    reg rst_n_slow_sync;

    // Synchronize reset release to the fast clock domain
    always @(posedge clk_fast or negedge rst_n) begin
        if (!rst_n) begin
            rst_n_fast_m    <= 1'b0;
            rst_n_fast_sync <= 1'b0;
        end else begin
            rst_n_fast_m    <= 1'b1;
            rst_n_fast_sync <= rst_n_fast_m;
        end
    end

    // Synchronize reset release to the slow clock domain
    always @(posedge clk_slow or negedge rst_n) begin
        if (!rst_n) begin
            rst_n_slow_m    <= 1'b0;
            rst_n_slow_sync <= 1'b0;
        end else begin
            rst_n_slow_m    <= 1'b1;
            rst_n_slow_sync <= rst_n_slow_m;
        end
    end

    // ---------------------------------------------------------
    // 2. Internal connections
    // ---------------------------------------------------------
    wire        fir_clk_fast;

    wire [15:0] fir_data_out;
    wire        fir_valid_out;

    wire        fifo_wfull;
    wire [15:0] fifo_rdata;
    wire        fifo_rempty;

    wire        uart_rinc;

    // ---------------------------------------------------------
    // 3. Ungated clock path
    // ---------------------------------------------------------
    power_controller_no_cg pwr_ctrl_inst (
        .clk_fast       (clk_fast),
        .rst_n          (rst_n_fast_sync),
        .valid_in       (valid_in),
        .gated_clk_fast (fir_clk_fast)
    );

    // ---------------------------------------------------------
    // 4. FIR filter
    // ---------------------------------------------------------
    fir_4tap fir_inst (
        .clk_fast  (fir_clk_fast),
        .rst_n     (rst_n_fast_sync),
        .data_in   (data_in),
        .valid_in  (valid_in),
        .data_out  (fir_data_out),
        .valid_out (fir_valid_out)
    );

    // ---------------------------------------------------------
    // 5. Asynchronous FIFO
    // ---------------------------------------------------------
    async_fifo_top fifo_inst (
        // Write clock domain
        .wclk   (clk_fast),
        .wrst_n (rst_n_fast_sync),
        .winc   (fir_valid_out),
        .wdata  (fir_data_out),
        .wfull  (fifo_wfull),

        // Read clock domain
        .rclk   (clk_slow),
        .rrst_n (rst_n_slow_sync),
        .rinc   (uart_rinc),
        .rdata  (fifo_rdata),
        .rempty (fifo_rempty)
    );

    // ---------------------------------------------------------
    // 6. UART transmitter
    // ---------------------------------------------------------
    uart_tx_16bit uart_inst (
        .clk     (clk_slow),
        .rst_n   (rst_n_slow_sync),
        .data_in (fifo_rdata),
        .rempty  (fifo_rempty),
        .rinc    (uart_rinc),
        .tx_out  (tx_serial)
    );

endmodule