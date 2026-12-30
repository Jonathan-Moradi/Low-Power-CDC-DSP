module async_fifo_top (
    // Write Domain (Connects to FIR)
    input  wire        wclk,
    input  wire        wrst_n,
    input  wire        winc,
    input  wire [15:0] wdata,
    output wire        wfull,

    // Read Domain (Connects to UART)
    input  wire        rclk,
    input  wire        rrst_n,
    input  wire        rinc,
    output wire [15:0] rdata,
    output wire        rempty
);

    // Internal Connections (Wires)
    wire [4:0] wptr_gray;    // Write pointer in Gray code
    wire [4:0] rptr_gray;    // Read pointer in Gray code
    wire [4:0] wptr_gray_s;  // Sync'd write pointer in read domain
    wire [4:0] rptr_gray_s;  // Sync'd read pointer in write domain
    wire [3:0] waddr;        // Physical write address
    wire [3:0] raddr;        // Physical read address
    
    // Write enable logic for memory - Only write if requested AND not full
    wire wclken;
    assign wclken = winc & ~wfull;

    // 1. Synchronizers
    
    // Sync read pointer into write domain (uses wclk)
    sync_2ff sync_r2w (
        .clk   (wclk),
        .rst_n (wrst_n),
        .d_in  (rptr_gray),
        .q_out (rptr_gray_s)
    );

    // Sync write pointer into read domain (uses rclk)
    sync_2ff sync_w2r (
        .clk   (rclk),
        .rst_n (rrst_n),
        .d_in  (wptr_gray),
        .q_out (wptr_gray_s)
    );

    // 2. Write Pointer and Full Flag Logic (Write Domain)
    wptr_full wptr_inst (
        .wclk        (wclk),
        .wrst_n      (wrst_n),
        .winc        (winc),
        .rptr_gray_s (rptr_gray_s),
        .wptr_gray   (wptr_gray),
        .waddr       (waddr),
        .wfull       (wfull)
    );

    // 3. Read Pointer and Empty Flag Logic (Read Domain)
    rptr_empty rptr_inst (
        .rclk        (rclk),
        .rrst_n      (rrst_n),
        .rinc        (rinc),
        .wptr_gray_s (wptr_gray_s),
        .rptr_gray   (rptr_gray),
        .raddr       (raddr),
        .rempty      (rempty)
    );

    // 4. Register-Based FIFO Memory
    fifo_mem mem_inst (
        .wclk   (wclk),
        .wclken (wclken),
        .waddr  (waddr),
        .raddr  (raddr),
        .wdata  (wdata),
        .rdata  (rdata)
    );

endmodule