module shift_register(
	input pclk,
	input preset_n,
	input ss_in,
	input send_data_in,
	input lsbfe_in,
	input cpha_in , cpol_in,
	input mosi_send_sclk_in,   
	input mosi_send_sclk0_in,  
	input miso_receive_sck_in,  
	input miso_receive_sclk0_in,   
	input [7:0] data_miso_in,
	input miso_in,
	input receive_data_in,
	output reg mosi_out,
	output [7:0] data_miso_out
					);

	reg[2:0] count , count1;
	reg[2:0] count2 ,count3;
	
	reg[7:0] shift_reg;
	reg[7:0] temp_reg;
	
	assign data_miso_out = receive_data_in ? temp_reg : 8'b0;
	
	always@(posedge pclk or negedge preset_n) begin
		if(!preset_n) begin
			shift_reg <= 8'b0;
		end
		else begin
			if (send_data_in) begin
				shift_reg <= data_miso_in;
			end
			
			else begin
				shift_reg <= shift_reg;
			end
		end
	end
	
	always@(posedge pclk or negedge preset_n) begin
		if(!preset_n) begin
			count <= 3'b000;
			count1 <= 3'b111;
			mosi_out <= 1'b0;
		end
		else begin
			if (!ss_in) begin
				if (cpha_in != cpol_in) begin
					if(lsbfe_in) begin
						if(count <= 3'd7) begin
							if (mosi_send_sclk0_in) begin
								mosi_out <= shift_reg[count];
								count <= count + 1'b1;
								end
							else begin
								mosi_out <= mosi_out;
							end
						end
						else begin
							count <= 3'd0;
							mosi_out<= 3'd0;
						end
					end
					
					else begin
						if (count1 >= 3'd0) begin
							if(mosi_send_sclk0_in) begin
								mosi_out <= shift_reg[count1];
								count1 <= count1 - 1'b1;
								end
							else begin
								mosi_out <= mosi_out;
							end
						end
						else begin
							mosi_out <= 3'd7;
							count1 <= 3'd7;
						end
					end
				end
				
				else if ( cpha_in == cpol_in) begin
					if(lsbfe_in) begin
						if(count <= 3'd7) begin
							if(mosi_send_sclk_in) begin
								count <= count + 1'b1;
								mosi_out <= shift_reg[count];
								end
							else begin
								mosi_out <= mosi_out;
							end
						end
							else begin
								mosi_out <= 3'd0;
								count <= 3'd0;
							end
						end
						
						else begin
							if(count1 >= 3'd0) begin
								if(mosi_send_sclk_in) begin
									count1 <= count1 - 1'b1;
									mosi_out <= shift_reg[count1];
									end
								else begin
									mosi_out <= mosi_out;
									end
								end
							else begin
								mosi_out <= 3'd7;
								count1 <= 3'd7;
							end
						end
					end
				end
				else begin
					mosi_out <= 1'b0;
				end
			end
		end
								
							
	always@(posedge pclk or negedge preset_n) begin
		if(!preset_n)begin
			temp_reg <= 8'b0;
			temp_reg <= 8'b0;
			count2 <= 3'b0;
			count3 <= 3'b0;
		end
		else begin
			if(!ss_in)begin	
				if(cpha_in != cpol_in)begin
					if(lsbfe_in) begin
						if(count2 <= 3'd7) begin
							if(miso_receive_sclk0_in)begin
								temp_reg[count2] <= miso_in;
								count2 <= count2 + 1'b1;
								end
							else begin
								temp_reg[count2] <= temp_reg[count2];
								count2 <= count2;
							end
						end
						else begin
							temp_reg[count2] <= 3'b0;
							count2 <= 3'b0;
						end
					end
					
					else begin
						if(count3 >= 3'd0) begin
							if(miso_receive_sclk0_in) begin
								temp_reg[count3] <= miso_in;
								count3 <= count3 + 1'b1;
								end
							else begin
								temp_reg[count3] <= temp_reg[count3];
								count3 <= count3;
								end
							end
							else begin
								temp_reg[count3] <= 3'd7;
								count3 <= 3'd7;
							end
						end
					end
								
					else if (cpha_in == cpol_in) begin
						if(lsbfe_in) begin
							if (count2 <= 3'd7) begin
								if ( miso_receive_sck_in) begin
									temp_reg[count2] <= miso_in;
									count2 <= count2 + 1'b1;
									end
								else begin
									temp_reg[count2] <= temp_reg[count2];
									count2 <= count2;
									end
								end
								else begin
									temp_reg[count2] <= 3'd0;
									count2 <= 3'd0;
									end
								end
								
								else begin
									if(count3 >= 3'd0) begin
										if(miso_receive_sck_in) begin
											temp_reg[count3] <= miso_in;
											count3 <= count3 + 1'b1;
											end
											else begin
												temp_reg[count3] <= temp_reg[count3];
												count3 <= count3;
											end
										end
										else begin
											temp_reg[count3] <= 3'd7;
											count3 <= 3'd7;
											end
										end
									end
								end			
								else begin
									temp_reg[count2] <= 8'b0;
									temp_reg[count3] <= 8'b0;
									count2 <= 3'b000;
									count3 <= 3'b111;
								end
							end
						end
									
							
endmodule
