module altclkctrl #(
    parameter clock_type = "AUTO",
    parameter ena_register_mode = "falling edge"
) (
    input  wire [3:0] inclk,     
    input  wire [1:0] clkselect, 
    input  wire       ena,
    output wire       outclk
);

    wire selected_clk;
    assign selected_clk = inclk[clkselect];
    assign outclk = selected_clk & ena;

endmodule