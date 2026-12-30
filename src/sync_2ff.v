module sync_2ff (
    input  wire       clk,   // Destination clock
    input  wire       rst_n, // Asynchronous reset
    input  wire [4:0] d_in,  // Async input (Gray code pointer)
    output reg  [4:0] q_out  // Synchronized output
);

    // Internal register for the first stage
    reg [4:0] q1;

    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            q1    <= 5'b00000;
            q_out <= 5'b00000;
        end else begin
            // 2-Stage shift register for synchronization
            q1    <= d_in;
            q_out <= q1;
        end
    end

endmodule