module fifo_mem (
    input  wire        wclk,
    input  wire        wclken, // Write Enable (usually: winc & ~wfull)
    input  wire [3:0]  waddr,  // 4-bit address for depth of 16
    input  wire [3:0]  raddr,  // 4-bit address for depth of 16
    input  wire [15:0] wdata,  // 16-bit data input
    output wire [15:0] rdata   // 16-bit data output
);

    // The memory array itself (16 words of 16 bits)
    // Force Quartus to synthesize this as standard logic cells (Registers) and NOT M9K blocks
    (* ramstyle = "logic" *) reg [15:0] mem [0:15];

    // Write operation (Synchronous to write clock)
    always @(posedge wclk) begin
        if (wclken) begin
            mem[waddr] <= wdata;
        end
    end

    // Read operation (Continuous assignment / Asynchronous read)
    // Allows data to be available immediately on the read port without extra latency
    assign rdata = mem[raddr];

endmodule