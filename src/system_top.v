module system_top (
    input  wire       clk_fast,  // 100MHz Clock
    input  wire       clk_slow,  // 10MHz Clock
    input  wire       rst_n,     // Asynchronous Reset (Active Low)
    input  wire [7:0] data_in,   // 8-bit input data to FIR
    input  wire       valid_in,  // Input valid signal
    output wire       tx_serial  // UART Serial Output
);

    // 1. Reset Synchronizers
	 
    reg rst_n_fast_m, rst_n_fast_sync;
    reg rst_n_slow_m, rst_n_slow_sync;

    // Fast Domain Reset Sync
    always @(posedge clk_fast or negedge rst_n) begin
        if (!rst_n) begin
            {rst_n_fast_sync, rst_n_fast_m} <= 2'b00;
        end else begin
            {rst_n_fast_sync, rst_n_fast_m} <= {rst_n_fast_m, 1'b1};
        end
    end

    // Slow Domain Reset Sync
    always @(posedge clk_slow or negedge rst_n) begin
        if (!rst_n) begin
            {rst_n_slow_sync, rst_n_slow_m} <= 2'b00;
        end else begin
            {rst_n_slow_sync, rst_n_slow_m} <= {rst_n_slow_m, 1'b1};
        end
    end

    // 2. Internal Interconnects (Wires)

    // Power Controller to FIR
    wire gated_clk_fast;
    
    // FIR to FIFO
    wire [15:0] fir_data_out;
    wire        fir_valid_out;
    wire        fifo_wfull;
    
    // FIFO to UART
    wire [15:0] fifo_rdata;
    wire        fifo_rempty;
    wire        uart_rinc;

    // 3. IP Instantiations

    // IP 2: Clock Gating Controller
    power_controller pwr_ctrl_inst (
        .clk_fast       (clk_fast),
        .rst_n          (rst_n_fast_sync), // Use synced reset
        .valid_in       (valid_in),
        .gated_clk_fast (gated_clk_fast)
    );

    // IP 1: FIR Filter 4-Tap
    fir_4tap fir_inst (
        .clk_fast  (gated_clk_fast),  // Uses GATED clock to save power!
        .rst_n     (rst_n_fast_sync),
        .data_in   (data_in),
        .valid_in  (valid_in),
        .data_out  (fir_data_out),
        .valid_out (fir_valid_out)
    );

    // IP 3: Asynchronous FIFO (16 words depth, 16-bit data)
    async_fifo_top fifo_inst (
        // Write Domain (Connects to FIR)
        .wclk   (clk_fast),        // Uses UNGATED clock to keep FIFO management alive
        .wrst_n (rst_n_fast_sync),
        .winc   (fir_valid_out),   // FIR output valid acts as write enable
        .wdata  (fir_data_out),
        .wfull  (fifo_wfull),
        
        // Read Domain (Connects to UART)
        .rclk   (clk_slow),
        .rrst_n (rst_n_slow_sync),
        .rinc   (uart_rinc),       // UART tells FIFO to increment
        .rdata  (fifo_rdata),
        .rempty (fifo_rempty)
    );

    // IP 4: UART Transmitter (9600 bps)
    uart_tx_16bit uart_inst (
        .clk     (clk_slow),
        .rst_n   (rst_n_slow_sync),
        .data_in (fifo_rdata),
        .rempty  (fifo_rempty),
        .rinc    (uart_rinc),
        .tx_out  (tx_serial)
    );

endmodule