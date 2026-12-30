module fir_4tap (
    input  wire        clk_fast,
    input  wire        rst_n,
    input  wire [7:0]  data_in,
    input  wire        valid_in,
    output reg  [15:0] data_out,
    output reg         valid_out
);

    // Shift register for the samples
    reg [7:0] x0, x1, x2, x3;
    
    // Internal register to delay the valid signal by 1 clock cycle to align the calculation stage with the valid output stage
    reg       valid_in_d1; 

    always @(posedge clk_fast or negedge rst_n) begin
        if (!rst_n) begin
            x0          <= 8'd0;
            x1          <= 8'd0;
            x2          <= 8'd0;
            x3          <= 8'd0;
            data_out    <= 16'd0;
            valid_in_d1 <= 1'b0;
            valid_out   <= 1'b0;
        end else begin
           
			  // Pipeline Stage 1: Shift valid signal
           
			   valid_in_d1 <= valid_in;
            valid_out   <= valid_in_d1;

            if (valid_in) begin
                
					 // Pipeline Stage 1: Shift data forward into registers
					 
                x0 <= data_in;
                x1 <= x0;
                x2 <= x1;
                x3 <= x2;
            end

            // Pipeline Stage 2: Calculate FIR equation using all shift registers
            // Given formula: (x[0] * 1) + (x[1] * 2) + (x[2] * 3) + (x[3] * 4)
          
			 if (valid_in_d1) begin
                data_out <= {8'd0, x0} + ({8'd0, x1} << 1) + (({8'd0, x2} << 1) + {8'd0, x2}) + ({8'd0, x3} << 2);
            end
        end
    end

endmodule