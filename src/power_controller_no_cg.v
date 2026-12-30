module power_controller_no_cg (
    input  wire clk_fast,
    input  wire rst_n,
    input  wire valid_in,
    output wire gated_clk_fast
);

    // Ungated version:
    // Pass the original clock directly to the FIR.
    //
    // rst_n and valid_in are intentionally unused
    // because the clock must remain active continuously.
    assign gated_clk_fast = clk_fast;

endmodule