module rptr_empty (
    input  wire       rclk,
    input  wire       rrst_n,
    input  wire       rinc,       // Read increment signal
    input  wire [4:0] wptr_gray_s,// Synchronized write pointer in Gray code
    output reg  [4:0] rptr_gray,  // Read pointer in Gray code (goes to synchronizer)
    output wire [3:0] raddr,      // Binary read address (goes to memory)
    output reg        rempty      // Empty flag
);

    reg  [4:0] rptr_bin;
    wire [4:0] rptr_bin_next;
    wire [4:0] rptr_gray_next;
    wire       rempty_val;

    // 1. Binary Counter Logic
    // Increment the binary pointer only if rinc is asserted and FIFO is not empty
    assign rptr_bin_next = rptr_bin + (rinc & ~rempty);

    // 2. Binary to Gray Conversion
    // XOR the binary value with itself shifted right by 1
    assign rptr_gray_next = (rptr_bin_next >> 1) ^ rptr_bin_next;

    // 3. Empty Flag Logic
    // FIFO is empty when the read gray pointer exactly matches the synchronized write gray pointer
    assign rempty_val = (rptr_gray_next == wptr_gray_s);

    // Output physical address (lower 4 bits of the binary pointer)
    assign raddr = rptr_bin[3:0];

    // Sequential Logic: Update registers on clock edge
    always @(posedge rclk or negedge rrst_n) begin
        if (!rrst_n) begin
            rptr_bin  <= 5'b00000;
            rptr_gray <= 5'b00000;
            rempty    <= 1'b1; // FIFO is empty upon reset
        end else begin
            rptr_bin  <= rptr_bin_next;
            rptr_gray <= rptr_gray_next;
            rempty    <= rempty_val;
        end
    end

endmodule