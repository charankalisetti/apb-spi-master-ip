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


module shift_register_tb();
	reg pclk, preset_n, ss_in;
	reg send_data_in, lsbfe_in;
	reg cpha_in, cpol_in;
	reg [7:0] data_mosi_in;
	reg miso_in, receive_data_in;

	reg [1:0] spi_mode_in;
	reg spiswai_in;
	reg [2:0] sppr_in, spr_in;

	// Single-driver wires directly connecting BR outputs to DUT inputs
	wire sclk_out;
	wire miso_sample_on_sclk_rising, miso_sample_on_sclk_falling;
	wire mosi_update_on_sclk_rising, mosi_update_on_sclk_falling;
	wire [11:0] BaudRateDivisor_out;
	wire mosi_out;
	wire [7:0] data_miso_out;

	shift_register DUT (
		.pclk(pclk),
		.P_aalreset(preset_n),
		.ss(ss_in),
		.send_data_in(send_data_in),
		.lsbfe_in(lsbfe_in),
		.cpha(cpha_in),
		.cpol(cpol_in),
		.mosi_update_on_sclk_rising_i(mosi_update_on_sclk_rising),
		.mosi_update_on_sclk_falling_i(mosi_update_on_sclk_falling),
		.miso_sample_on_sclk_rising_i(miso_sample_on_sclk_rising),
		.miso_sample_on_sclk_falling_i(miso_sample_on_sclk_falling),
		.data_mosi_in(data_mosi_in),
		.miso_in(miso_in),
		.receive_data_in(receive_data_in),
		.mosi_out(mosi_out),
		.data_miso_out(data_miso_out)
	);

	Baud_Rate_Generator_block BR (
		.pclk(pclk),
		.P_aalreset(preset_n),
		.spi_mode_i(spi_mode_in),
		.spiswai(spiswai_in),
		.sppr(sppr_in),
		.spr(spr_in),
		.cpol(cpol_in),
		.cpha(cpha_in),
		.ss(ss_in),
		.sclk_o(sclk_out),
		.miso_sample_on_sclk_rising_o(miso_sample_on_sclk_rising),
		.miso_sample_on_sclk_falling_o(miso_sample_on_sclk_falling),
		.mosi_update_on_sclk_rising_o(mosi_update_on_sclk_rising),
		.mosi_update_on_sclk_falling_o(mosi_update_on_sclk_falling),
		.BaudRateDivisor(BaudRateDivisor_out)
	);

	initial begin
		pclk = 1'b0;
		forever #5 pclk = ~pclk;
	end

	task initialize();
		begin
			preset_n        = 1'b0;
			ss_in           = 1'b1;
			send_data_in    = 1'b0;
			lsbfe_in        = 1'b1;
			cpha_in         = 1'b0;
			cpol_in         = 1'b0;
			data_mosi_in    = 8'b0;
			miso_in         = 1'b0;
			receive_data_in = 1'b0;
			spi_mode_in     = 2'b00;
			spiswai_in      = 1'b0;
			sppr_in         = 3'b000;
			spr_in          = 3'b001; // BaudRateDivisor = 4
		end
	endtask

	task reset();
		begin
			@(negedge pclk);
			preset_n = 1'b0;
			@(negedge pclk);
			preset_n = 1'b1;
		end
	endtask

	task run_transfer(input [7:0] tx_data, input [7:0] rx_data, input lsb);
		integer i;
		begin
			// 1. Load TX byte and pulse send_data_in
			@(negedge pclk);
			data_mosi_in = tx_data;
			lsbfe_in     = lsb;
			send_data_in = 1'b1;

			// 2. Assert ss_in low and present first MISO bit (CPHA = 0)
			@(negedge pclk);
			send_data_in = 1'b0;
			ss_in        = 1'b0;
			miso_in      = lsb ? rx_data[0] : rx_data[7];

			// 3. Update remaining 7 MISO bits on falling SCLK edges
			for (i = 1; i <= 7; i = i + 1) begin
				@(negedge sclk_out);
				miso_in = lsb ? rx_data[i] : rx_data[7 - i];
			end

			// 4. Wait for 8th rising SCLK edge + 1 Pclk for sample flag capture
			@(posedge sclk_out);
			@(posedge pclk);
			@(negedge pclk);
			ss_in = 1'b1; // Deassert slave select after 8 bits

			// 5. Pulse receive_data_in and verify received byte
			receive_data_in = 1'b1;
			@(posedge pclk);
			#1;
			if (data_miso_out === rx_data)
				$display("PASS: TX=%b | Expected RX=%b | Got RX=%b", tx_data, rx_data, data_miso_out);
			else
				$display("FAIL: TX=%b | Expected RX=%b | Got RX=%b", tx_data, rx_data, data_miso_out);
			@(negedge pclk);
			receive_data_in = 1'b0;
		end
	endtask

	initial begin
		initialize();
		reset();
		// Test 1: LSB-first (lsbfe = 1)
		run_transfer(8'b1010_1001, 8'b0011_0110, 1'b1);
		#1000;
		// Test 2: MSB-first (lsbfe = 0)
		run_transfer(8'b1100_0101, 8'b1001_1110, 1'b0);
		#1000 $finish;
	end

endmodule
