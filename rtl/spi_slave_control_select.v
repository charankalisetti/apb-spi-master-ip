module spi_slave_control_select (
		input Pclk, Preset_n,
		input mstr_in,
		input spiswai_in,
		input [1:0]spi_mode_in,
		input send_data_in,
		input [11:0]BaudRateDivisor,
		output reg receive_data_out,
		output reg ss,
		output tip_out );
		
		wire [15:0] target;
		reg [15:0] count ;
		assign tip_out = ~ss ;
		reg rcv ;
		assign target = 4'd8 * BaudRateDivisor ;
		

    always @(posedge Pclk or negedge Preset_n) begin
        if (!Preset_n) begin
            ss               <= 1'b1;
            count            <= 16'hffff; // Idle marker: 16 ones (65,535 unsigned); signed display shows -1.
            rcv              <= 1'b0;
            receive_data_out <= 1'b0;
        end else begin
            receive_data_out <= rcv;

            // Default to idle; active-transfer conditions override these values.
            ss    <= 1'b1;
            count <= 16'hffff;
            rcv   <= 1'b0;

            if (mstr_in && ((spi_mode_in == 2'b00) ||
                            (!spiswai_in && (spi_mode_in == 2'b01)))) begin
                if (send_data_in) begin
                    // Start flag only: ss selects the peripheral; MOSI carries the byte.
                    ss    <= 1'b0;
                    count <= 16'b0; // Start counting this transfer from zero.
                end else if (count < target - 1'b1) begin
                    // Count up to the final value while keeping the peripheral selected.
                    count <= count + 1'b1; // Advance by one on each Pclk edge.
                    ss    <= 1'b0;
                end else if (count == target - 1'b1) begin
                    // The final count interval is done: end selection and mark the byte ready.
                    // receive_data_out copies this rcv value on the next Pclk edge.
                    rcv <= 1'b1;
                end
            end
        end
    end
endmodule




/*
Master and slave are the two roles in an SPI transfer.
Role	What it does
Master	Starts the transfer, makes the SCLK clock, and pulls SS low to choose a slave device. 
It sends bits on MOSI and reads bits on MISO.
Slave	Waits for the master to select it with SS low. It follows the master’s SCLK, reads MOSI, and sends replies on MISO.


Think of the master as the person who starts a conversation and sets its pace. The slave waits to be called and then replies.

In your project, the SPI block is designed to act as a master:
 it creates SCLK and drives ss to select an external peripheral. 
 Setting mstr low makes this control block stay idle; 
 it does not make this RTL operate as an SPI slave.
 */