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
	input [7:0] data_mosi_in, // Renamed from data_miso_in (connects to APB mosi_data_out)
	input miso_in,
	input receive_data_in,
	output reg mosi_out,
	output [7:0] data_miso_out
);

	reg [2:0] count;
	reg [2:0] count1;
	reg [2:0] count2;
	reg [2:0] count3;

	reg [7:0] shift_reg;
	reg [7:0] temp_reg;

	wire mosi_enable;
	wire miso_enable;

	assign mosi_enable = (cpha == cpol) ?
	                     mosi_update_on_sclk_rising_i :
	                     mosi_update_on_sclk_falling_i;
	assign miso_enable = (cpha == cpol) ?
	                     miso_sample_on_sclk_rising_i :
	                     miso_sample_on_sclk_falling_i;

	// Keep received byte visible until the next transfer starts
	assign data_miso_out = temp_reg;

	// Load transmit byte when transfer starts
	always @(posedge pclk or negedge P_aalreset) begin
		if (!P_aalreset)
			shift_reg <= 8'b0;
		else if (send_data_in)
			shift_reg <= data_mosi_in;
	end

	// Shift out MOSI bit-by-bit
	always @(posedge pclk or negedge P_aalreset) begin
		if (!P_aalreset) begin
			count    <= 3'd0;
			count1   <= 3'd7;
			mosi_out <= 1'b0;
		end
		else if (send_data_in) begin
			count    <= 3'd0;
			count1   <= 3'd7;
			mosi_out <= lsbfe_in ? data_mosi_in[0] : data_mosi_in[7];
		end
		else if (ss) begin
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

	// Sample incoming MISO bit-by-bit
	always @(posedge pclk or negedge P_aalreset) begin
		if (!P_aalreset) begin
			temp_reg <= 8'b0;
			count2   <= 3'd0;
			count3   <= 3'd7;
		end
		else if (send_data_in) begin
			temp_reg <= 8'b0;
			count2   <= 3'd0;
			count3   <= 3'd7;
		end
		else if (ss) begin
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

