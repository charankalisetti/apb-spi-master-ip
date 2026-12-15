/* module shift_register_tb;
	reg pclk;
	reg preset_n;
	reg ss_in;
	reg send_data_in;
	reg lsbfe_in;
	reg cpha_in;
	reg cpol_in;
	reg mosi_update_on_sclk_rising_i;   
	reg mosi_update_on_sclk_falling_i;
	reg miso_sample_on_sclk_rising_i;  
	reg miso_sample_on_sclk_falling_i; 
	reg [7:0] data_mosi_in;
	reg miso_in;
	reg receive_data_in;
	
	wire mosi_out;
	wire [7:0] data_miso_out;	
	
	
	
	
	shift_register DUT     (.pclk(pclk) ,
							.P_aalreset(preset_n),
							.ss(ss_in),
							.send_data_in(sane_data_in),
							.lsbfe_in(lsbfe_in),
							.cpha(cpha_in),
							.cpol(cpol_in),
							.mosi_update_on_sclk_rising_i(mosi_update_on_sclk_rising_i),
							.mosi_update_on_sclk_falling_i(mosi_update_on_sclk_falling_i),
							.miso_sample_on_sclk_rising_i(miso_sample_on_sclk_rising_i),
							.miso_sample_on_sclk_falling_i(miso_sample_on_sclk_falling_i),
							.data_miso_in(data_miso_in),
							.miso_in(miso_in),
							.receive_data_in(receive_data_in),
							.mosi_out(mosi_out),
							.data_miso_out(data_miso_out)
						);
	
	
	
	reg [1:0] spi_mode_in ;
	reg spiswai_in;
	reg [2:0] sppr_in ,spr_in ;
	wire sclk_out ;
	wire  miso_sample_on_sclk_rising_o;
	wire miso_sample_on_sclk_falling_o;
	wire mosi_update_on_sclk_rising_o;
	wire  mosi_update_on_sclk_falling_o;
	wire [11:0] BaudRateDivisor_out;
	
	
	Baud_Rate_Generator_block BR ( 
						  .spi_mode_i(spi_mode_in),
						  .spiswai(spiswai_in),
						  .sppr(sppr_in),
						  .spr(spr_in),
						  .sclk_o(sclk_out),
						  .miso_sample_on_sclk_rising_o(miso_sample_on_sclk_rising_o),
						  .miso_sample_on_sclk_falling_o(miso_sample_on_sclk_falling_o),
						  .mosi_update_on_sclk_rising_o(miso_send_pos_sclk_out),
						  .mosi_update_on_sclk_falling_o(miso_send_neg_sclk_out),
						  .BaudRateDivisor(BaudRateDivisor_out)
						);
	
	initial 
				begin
					pclk = 1'b0 ;
					forever #5 pclk = ~pclk ;
				end
	
always @(*) begin
		if(!preset_n) begin
			mosi_update_on_sclk_rising_i = 1'b0;
			mosi_update_on_sclk_falling_i = 1'b0;
			miso_sample_on_sclk_rising_i = 1'b0;
			miso_sample_on_sclk_falling_i = 1'b0;
		end
		
		else begin
			mosi_update_on_sclk_rising_i = mosi_update_on_sclk_rising_o;
			mosi_update_on_sclk_falling_i= mosi_update_on_sclk_falling_o;
			miso_sample_on_sclk_rising_i = miso_sample_on_sclk_rising_o;
			miso_sample_on_sclk_falling_i = miso_sample_on_sclk_falling_o;
		end
	end	
	
	
	task initialize;
		begin
			pclk = 1'b0;
			preset_n= 1'b0;
			ss_in= 1'b1;
			send_data_in= 1'b0;
			lsbfe_in= 1'b0;
			cpha_in= 1'b0 ;
			cpol_in= 1'b0;
			mosi_update_on_sclk_rising_i= 1'b0;
			mosi_update_on_sclk_falling_i= 1'b0;
			miso_sample_on_sclk_rising_i = 1'b0;
			miso_sample_on_sclk_falling_i = 1'b0;
			data_mosi_in = 1'b0;
			miso_in = 1'b0;
			receive_data_in = 1'b0;
		//	mosi_out = 1'b0;
		//	data_miso_out = 1'b0 ;
			spi_mode_in = 2'b0;
			spiswai_in = 1'b0;
			sppr_in = 3'b0;
			spr_in = 3'b0;
		end
	endtask
	
	task reset;
		begin
			@(negedge pclk)
			preset_n = 1'b0 ;
			@(negedge pclk)
			preset_n = 1'b1 ;
		end
	endtask
	
	task stimulus;
		begin
			@(negedge pclk)
			ss_in = 1'b0 ;
			spr_in = 3'b010 ;
			sppr_in = 3'b000 ;
			spi_mode_in = 1'b1 ;
			spiswai_in = 1'b0 ;
			cpol_in = 1'b1 ;
			cpha_in = 1'b1 ;
		end
	endtask
	
	task send_stimulus(input [7:0]data, input lsb);
		begin
			@(negedge pclk)
			send_data_in = 1'b1 ;
			data_mosi_in = data ;
			lsbfe_in = lsb ;
			@(negedge pclk)
			send_data_in = 1'b0 ;
		end
	endtask
	
	task receive_stimulus(input[7:0]data);
		integer i ;
		begin
			miso_in= 1'b0 ;
			wait(~ss_in);
			miso_in = data[7] ;
			
			
		end
	endtask
	
	task receive_data();
		begin
			@(posedge pclk);
			receive_data_in = 1'b1;
			@(posedge pclk);
			receive_data_in = 1'b0;
		end
	endtask
	
	initial begin
		initialize;
		reset;
		stimulus;
		send_stimulus(8'b10101001, 1'b1);
		receive_stimulus(8'b00110110);
		receive_data;
	end
	
	initial #5000 $finish;
	
endmodule

*/


module shift_register_tb();
	reg pclk, preset_n, ss_in;
	reg send_data_in, lsbfe_in;
	reg cpha_in, cpol_in;
	reg mosi_update_on_sclk_rising_i, mosi_update_on_sclk_falling_i;
	reg miso_sample_on_sclk_rising_i, miso_sample_on_sclk_falling_i;
	reg [7:0] data_mosi_in;
	reg miso_in, receive_data_in;

	wire mosi_out;
	wire [7:0] data_miso_out;


	shift_register DUT (.pclk(pclk), .P_aalreset(preset_n), .ss(ss_in), .send_data_in(send_data_in), .lsbfe_in(lsbfe_in), .cpha(cpha_in), .cpol(cpol_in),
														.mosi_update_on_sclk_rising_i(mosi_update_on_sclk_rising_i), .mosi_update_on_sclk_falling_i(mosi_update_on_sclk_falling_i),
														.miso_sample_on_sclk_rising_i(miso_sample_on_sclk_rising_i), .miso_sample_on_sclk_falling_i(miso_sample_on_sclk_falling_i),
														.data_miso_in(data_mosi_in), .miso_in(miso_in), .receive_data_in(receive_data_in), .mosi_out(mosi_out), .data_miso_out(data_miso_out));

	reg [1:0] spi_mode_in;
	reg spiswai_in;
	reg [2:0] sppr_in, spr_in;

	wire sclk_out;
	wire miso_sample_on_sclk_rising_o, miso_sample_on_sclk_falling_o;
	wire mosi_update_on_sclk_rising_o, mosi_update_on_sclk_falling_o;
	wire [11:0] BaudRateDivisor_out;


	Baud_Rate_Generator_block BR (.pclk(pclk), .P_aalreset(preset_n), .spi_mode_i(spi_mode_in), .spiswai(spiswai_in), .sppr(sppr_in), .spr(spr_in),
											.cpol(cpol_in), .cpha(cpha_in), .ss(ss_in), .sclk_o(sclk_out), .miso_sample_on_sclk_rising_o(miso_sample_on_sclk_rising_o),
											.miso_sample_on_sclk_falling_o(miso_sample_on_sclk_falling_o), .mosi_update_on_sclk_rising_o(mosi_update_on_sclk_rising_o), .mosi_update_on_sclk_falling_o(mosi_update_on_sclk_falling_o),
											.BaudRateDivisor(BaudRateDivisor_out));

	initial begin
		pclk = 0;
		forever #5 pclk = ~pclk;
	end

	always @(*) begin
		if(!preset_n) begin
			mosi_update_on_sclk_rising_i = 1'b0;
			mosi_update_on_sclk_falling_i = 1'b0;
			miso_sample_on_sclk_rising_i = 1'b0;
			miso_sample_on_sclk_falling_i = 1'b0;
		end

		else begin
			mosi_update_on_sclk_rising_i = mosi_update_on_sclk_rising_o;
			mosi_update_on_sclk_falling_i = mosi_update_on_sclk_falling_o;
			miso_sample_on_sclk_rising_i = miso_sample_on_sclk_rising_o;
			miso_sample_on_sclk_falling_i = miso_sample_on_sclk_falling_o;
		end
	end

	task reset();
		begin
			@(negedge pclk);
			preset_n = 1'b0;
			@(negedge pclk);
			preset_n = 1'b1;
		end
	endtask

	task initialize();
		begin
			preset_n = 1'b0;
			ss_in = 1'b1;
			send_data_in = 1'b0;
			lsbfe_in = 1'b1;
			cpha_in = 1'b0;
			cpol_in = 1'b0;
			mosi_update_on_sclk_rising_i = 1'b0;
			mosi_update_on_sclk_falling_i = 1'b0;
			miso_sample_on_sclk_rising_i = 1'b0;
			miso_sample_on_sclk_falling_i = 1'b0;
			data_mosi_in = 8'b0;
			miso_in = 1'b0;
			receive_data_in = 1'b0;
			spi_mode_in = 2'b0;
			spiswai_in = 1'b0;
			sppr_in = 3'b0;
			spr_in = 3'b0;
		end
	endtask

	task stimulus();
		begin
			@(negedge pclk);
			//ss_in = 1'b0;
			sppr_in = 3'b000;
			spr_in = 3'b001;
			spi_mode_in = 2'b01;
			spiswai_in = 1'b0;
			cpol_in = 1'b0;
			cpha_in = 1'b0;
		end
	endtask

	task send_stimulus(input [7:0] data, input lsb);
		begin
			@(negedge pclk);
			data_mosi_in = data;
		//	ss_in = 1'b0;
			send_data_in = 1'b1;
			lsbfe_in = lsb;
			@(negedge pclk);
			send_data_in = 1'b0;
			ss_in = 1'b0 ;
		end
	endtask

	task receive_stimulus(input [7:0] data, input integer i);
		begin
			ss_in = 1'b0;
			miso_in = 1'b0;
			wait(~ss_in);
			for (i=0; i<=7; i=i+1) begin
				@(posedge sclk_out)
					begin
						miso_in = data[i];
					end
			end
		end
	endtask

	task receive_data();
		begin
			@(posedge pclk);
			receive_data_in = 1'b1;
			@(posedge pclk);
			receive_data_in = 1'b0;
		end
	endtask

	initial begin
		initialize;
		reset;
		stimulus;
		send_stimulus(8'b10101001, 1'b1);
		receive_stimulus(8'b00110110, 0);
		receive_data;
	end

	initial #5000 $finish;

endmodule

