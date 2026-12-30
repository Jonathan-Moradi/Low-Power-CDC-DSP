module wptr_full (
    input  wire       wclk,
    input  wire       wrst_n,
    input  wire       winc,       // Write increment signal
    input  wire [4:0] rptr_gray_s,// Synchronized read pointer in Gray code
    output reg  [4:0] wptr_gray,  // Write pointer in Gray code (goes to synchronizer)
    output wire [3:0] waddr,      // Binary write address (goes to memory)
    output reg        wfull       // Full flag
);

    reg  [4:0] wptr_bin;
    wire [4:0] wptr_bin_next;
    wire [4:0] wptr_gray_next;
    wire       wfull_val;

    // 1. Binary Counter Logic
    // Increment the binary pointer only if winc is asserted and FIFO is not full
    assign wptr_bin_next = wptr_bin + (winc & ~wfull);

    // 2. Binary to Gray Conversion
    // XOR the binary value with itself shifted right by 1
    assign wptr_gray_next = (wptr_bin_next >> 1) ^ wptr_bin_next;

    // 3. Full Flag Logic
    // FIFO is full when the MSB and 2nd MSB of the write and read gray pointers are different and all other bits are identical.
    assign wfull_val = (wptr_gray_next == {~rptr_gray_s[4:3], rptr_gray_s[2:0]});

    // Output physical address (lower 4 bits of the binary pointer)
    assign waddr = wptr_bin[3:0];

    // Sequential Logic: Update registers on clock edge
    always @(posedge wclk or negedge wrst_n) begin
        if (!wrst_n) begin
            wptr_bin  <= 5'b00000;
            wptr_gray <= 5'b00000;
            wfull     <= 1'b0;
        end else begin
            wptr_bin  <= wptr_bin_next;
            wptr_gray <= wptr_gray_next;
            wfull     <= wfull_val;
        end
    end

endmodule