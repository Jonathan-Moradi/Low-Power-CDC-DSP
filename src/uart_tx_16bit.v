module uart_tx_16bit (
    input  wire        clk,      // Slow clock (10MHz)
    input  wire        rst_n,    // Asynchronous reset
    input  wire [15:0] data_in,  // 16-bit Data from FIFO (rdata)
    input  wire        rempty,   // FIFO empty flag (rempty)
    output reg         rinc,     // Read increment to FIFO
    output reg         tx_out    // Serial UART TX line
);

    // 1. Baud Rate Generator (10MHz to 9600 baud)
    // Calculation: 10,000,000 / 9600 = 1041.66
    // We count 1042 cycles per bit (from 0 to 1041).
	 
	 localparam IDLE  = 2'b00;
    localparam START = 2'b01;
    localparam DATA  = 2'b10;
    localparam STOP  = 2'b11;
	 
    reg [15:0] shift_reg;
    reg [3:0]  bit_cnt;   // Counts 0 to 15 (16 bits total)
	 reg [1:0]  state;
    reg [10:0] baud_cnt;
    wire       baud_tick;

    assign baud_tick = (baud_cnt == 11'd1041);

    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            baud_cnt <= 11'd0;
        end else begin
            if (state == IDLE && rempty) begin
                baud_cnt <= 11'd0; // Keep counter zeroed when waiting
            end else if (baud_tick) begin
                baud_cnt <= 11'd0; // Reset counter every baud tick
            end else begin
                baud_cnt <= baud_cnt + 1'b1; // Increment counter
            end
        end
    end

    // 2. UART Transmitter State Machine

    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            state     <= IDLE;
            shift_reg <= 16'd0;
            bit_cnt   <= 4'd0;
            tx_out    <= 1'b1; // UART idle state is HIGH
            rinc      <= 1'b0;
        end else begin
            // Default value for rinc: ensures it's exactly a 1-cycle pulse
            rinc <= 1'b0;

            case (state)
                IDLE: begin
                    tx_out  <= 1'b1;
                    bit_cnt <= 4'd0;
                    
                    if (!rempty) begin
                        // FIFO is not empty -> We have data
                        shift_reg <= data_in; // 1. Capture the data
                        rinc      <= 1'b1;    // 2. Pulse rinc to tell FIFO we read it
                        state     <= START;   // 3. Move to transmit
                    end
                end

                START: begin
                    tx_out <= 1'b0; // Start bit is always LOW (0)
                    if (baud_tick) begin
                        state <= DATA;
                    end
                end

                DATA: begin
                    tx_out <= shift_reg[0]; // Transmit LSB first (Standard UART)
                    if (baud_tick) begin
                        shift_reg <= {1'b0, shift_reg[15:1]}; // Shift right
                        
                        if (bit_cnt == 4'd15) begin
                            state <= STOP; // Finished 16 bits
                        end else begin
                            bit_cnt <= bit_cnt + 1'b1;
                        end
                    end
                end

                STOP: begin
                    tx_out <= 1'b1; // Stop bit is always HIGH (1)
                    if (baud_tick) begin
                        state <= IDLE; // Return to idle, ready for next byte
                    end
                end
            endcase
        end
    end

endmodule