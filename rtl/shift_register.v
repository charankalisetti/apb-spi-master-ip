module shift_register(
	input pclk,
	input P_aalreset,
	input ss,
	input send_data_in,
	input lsbfe_in,
	input cpha,
	input cpol,
	input mosi_update_on_sclk_rising_i,
	input mosi_update_on_sclk_falling_i,
	input miso_sample_on_sclk_rising_i,
	input miso_sample_on_sclk_falling_i,
	input [7:0] data_miso_in,
	input miso_in,
	input receive_data_in,
	output reg mosi_out,
	output [7:0] data_miso_out
);

	// Bit positions for LSB-first and MSB-first transfers.
	reg [2:0] count;
	reg [2:0] count1;
	reg [2:0] count2;
	reg [2:0] count3;

	// shift_reg stores the byte to send. temp_reg collects received bits.
	reg [7:0] shift_reg;
	reg [7:0] temp_reg;

	wire mosi_enable;
	wire miso_enable;

	// Match the timing-flag choice currently produced by the baud generator.
	assign mosi_enable = (cpha == cpol) ?
	                     mosi_update_on_sclk_rising_i :
	                     mosi_update_on_sclk_falling_i;
	assign miso_enable = (cpha == cpol) ?
	                     miso_sample_on_sclk_rising_i :
	                     miso_sample_on_sclk_falling_i;

	// Show the saved receive byte only when the control block marks it ready.
	assign data_miso_out = receive_data_in ? temp_reg : 8'b0;

	// Load the complete transmit byte when a transfer is requested.
	always @(posedge pclk or negedge P_aalreset) begin
		if (!P_aalreset)
			shift_reg <= 8'b0;
		else if (send_data_in)
			shift_reg <= data_miso_in;
	end

	// Send one MOSI bit whenever the selected baud timing flag is asserted.
	always @(posedge pclk or negedge P_aalreset) begin
		if (!P_aalreset) begin
			count   <= 3'd0;
			count1  <= 3'd7;
			mosi_out <= 1'b0;
		end
		else if (send_data_in) begin
			// Start each byte at the first bit selected by lsbfe_in.
			count    <= 3'd0;
			count1   <= 3'd7;
			mosi_out <= lsbfe_in ? data_miso_in[0] : data_miso_in[7];
		end
		else if (ss) begin
			// When the peripheral is not selected, return MOSI and indexes to idle.
			count    <= 3'd0;
			count1   <= 3'd7;
			mosi_out <= 1'b0;
		end
		else if (mosi_enable) begin
			if (lsbfe_in) begin
				mosi_out <= shift_reg[count];
				count    <= count + 1'b1;
			end
			else begin
				mosi_out <= shift_reg[count1];
				count1   <= count1 - 1'b1;
			end
		end
	end

	// Sample one incoming MISO bit on the selected receive timing flag.
	always @(posedge pclk or negedge P_aalreset) begin
		if (!P_aalreset) begin
			temp_reg <= 8'b0;
			count2   <= 3'd0;
			count3   <= 3'd7;
		end
		else if (send_data_in) begin
			// Clear the previous byte when a new transfer starts.
			temp_reg <= 8'b0;
			count2   <= 3'd0;
			count3   <= 3'd7;
		end
		else if (ss) begin
			// Keep the completed byte for APB to read; reset only the bit indexes.
			count2 <= 3'd0;
			count3 <= 3'd7;
		end
		else if (miso_enable) begin
			if (lsbfe_in) begin
				temp_reg[count2] <= miso_in;
				count2 <= count2 + 1'b1;
			end
			else begin
				temp_reg[count3] <= miso_in;
				count3 <= count3 - 1'b1;
			end
		end
	end

endmodule
