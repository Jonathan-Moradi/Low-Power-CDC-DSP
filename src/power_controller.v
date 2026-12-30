module power_controller (
    input  wire clk_fast,
    input  wire rst_n,
    input  wire valid_in,
    output wire gated_clk_fast
);

    // 4-bit counter to count up to 10 idle cycles
    reg [3:0] idle_cnt;
    reg       clk_en;

    always @(posedge clk_fast or negedge rst_n) begin
        if (!rst_n) begin
            idle_cnt <= 4'd0;
            clk_en   <= 1'b1; // Default: clock is enabled
        end else begin
            if (valid_in) begin
                // New valid data arrived -> Reset counter, enable clock
                idle_cnt <= 4'd0;
                clk_en   <= 1'b1;
            end else if (idle_cnt < 4'd10) begin
                // No valid data -> cunter++
                idle_cnt <= idle_cnt + 1'b1;
                
                // If we reach 9 (which means 10 cycles of 0 will be completed on the next edge)
                if (idle_cnt == 4'd9) begin
                    clk_en <= 1'b0; // Disable clock
                end
            end
        end
    end

    // Altera/Intel ALTCLKCTRL IP Instantiation
    // Direct instantiation prevents the need to use Quartus IP Catalog GUI
    // The primitive name in Cyclone IV is 'altclkctrl'
    altclkctrl #(
        .clock_type("GLOBAL CLOCK"),
        .ena_register_mode("falling edge")
    ) clkctrl_inst (
        .inclk       ({3'b000, clk_fast}), // inclk is a 4-bit bus, we only use bit 0
        .clkselect   (2'b00),              // Select inclk[0]
        .ena         (clk_en),             // Enable signal from our counter
        .outclk      (gated_clk_fast)      // The safely gated clock for the FIR
    );

endmodule