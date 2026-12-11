module spi_slave_control_select_tb;
		reg  Pclk, Preset_n;
		reg mstr_in;
		reg spiswai_in;
		reg [1:0]spi_mode_in;
		reg send_data_in;
		reg [11:0] BaudRateDivisor;
		wire receive_data_out;
		wire ss_out;
		wire tip_out;
		
		
		spi_slave_control_select DUT (
								.Pclk(Pclk),
								.Preset_n(Preset_n),
								.mstr_in(mstr_in),
								.spiswai_in(spiswai_in),
								.spi_mode_in(spi_mode_in),
								.send_data_in(send_data_in),
								.BaudRateDivisor(BaudRateDivisor),
								.receive_data_out(receive_data_out),
								.ss_out(ss_out),
								.tip_out(tip_out)
								);
								
		initial 
				begin
					Pclk = 1'b0 ;
					forever #5 Pclk = ~Pclk ;
				end
								
		task initialize;
			begin
				Pclk = 1'b0;
				Preset_n = 1'b0;
				mstr_in = 1'b0;
				spiswai_in = 1'b0;
				spi_mode_in = 2'b00;
				send_data_in = 1'b0;
				BaudRateDivisor = 12'b0;
			end
		endtask
		
		
		task reset;
			begin
				@(negedge Pclk)
				Preset_n = 1'b0 ;
				#1;
				@(negedge Pclk)
				Preset_n = 1'b1;
				#1;
			end
		endtask  
		
		task stimulus;
			begin
				@(negedge Pclk)
					mstr_in =1'b1;
					spiswai_in= 1'b0;
					spi_mode_in= 2'b01;
					send_data_in=1'b1;
					@(negedge Pclk)
					send_data_in=1'b0;
			end
		endtask
		
		initial 
			begin
				initialize;
				reset;
				BaudRateDivisor=12'd4;
				stimulus;
				#500;
				$finish;
			end
endmodule

		
