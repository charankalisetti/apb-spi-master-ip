module apb_slave_interface_tb();
reg pclk,preset_n,pwrite_in,psel_in,penable_in,ss_in,recieve_data_in,tip_in;
reg[2:0]paddr_in;
reg[7:0]pwdata_in,miso_data_in;
wire mstr_out,cpol_out,cpha_out,lsbfe_out,spiswai_out,pready_out,pslverr_out;
wire spi_interrupt_req_out;
wire send_data_out;
wire[2:0]sppr_out,spr_out;
wire[7:0]pr_data_out;
wire[1:0]spi_mode_out;
wire [7:0]mosi_data_out;
 
 
 apb_slave_interface DUT (.pclk(pclk),
						  .preset_n(preset_n),
						  .pwrite_in(pwrite_in),
						  .psel_in(psel_in),
						  .penable_in(penable_in),
						  .ss_in(ss_in),
						  .recieve_data_in(recieve_data_in),
						  .tip_in(tip_in),
						  .paddr_in(paddr_in),
						  .pwdata_in(pwdata_in),
						  .miso_data_in(miso_data_in),
						  .mstr_out(mstr_out),
						  .cpol_out(cpol_out),
						  .cpha_out(cpha_out),
						  .lsbfe_out(lsbfe_out),
						  .spiswai_out(spiswai_out),
						  .pready_out(pready_out),
						  .pslverr_out(pslverr_out),
						  .spi_interrupt_req_out(spi_interrupt_req_out),
						  .send_data_out(send_data_out),
						  .sppr_out(sppr_out),
						  .spr_out(spr_out),
						  .pr_data_out(pr_data_out),
						  .spi_mode_out(spi_mode_out),
						  .mosi_data_out(mosi_data_out)	
						);
 
 initial 
 begin
	 pclk=1'b0;
	 forever #5 pclk=~pclk;
 end
 
 task reset();
	 begin
		 @(negedge pclk);
		 preset_n=1'b0;
		 @(negedge pclk);
		 preset_n=1'b1;
	 end
 endtask

	//initilize the input signal 
task initialize() ;
	begin 
		pclk = 1'b0;
		preset_n = 1'b0;
		paddr_in =	3'b000 ;
		pwrite_in  = 1'b0 ;
		psel_in = 1'b1;
		penable_in = 1'b0;
		pwdata_in = 8'b0;
		ss_in =1'b1 ;
		miso_data_in = 8'b0;
		recieve_data_in = 1'b0;
		tip_in = 1'b0;
	end 
endtask 

task write_register(input[7:0] cr1, cr2, br);
	begin
		//cr1
		@(negedge pclk)
		psel_in = 1'b0;  
		
		@(negedge pclk)
		paddr_in = 3'b000;
		pwrite_in = 1'b1;
		psel_in = 1'b1;
		penable_in = 1'b0 ;
		pwdata_in = cr1 ;
		//setup state
		
		@(negedge pclk)
		paddr_in = 3'b000;
		pwrite_in = 1'b1;
		psel_in = 1'b1;
		penable_in = 1'b1 ;
		pwdata_in = cr1 ;
		//access state
		
		@(negedge pclk)
		wait(pready_out)
		penable_in = 0 ;
		//idle state
///////////////////////////////////////////////////////		
		
		//cr2
		
		@(negedge pclk)
		psel_in = 1'b0; 
		
		@(negedge pclk)
		paddr_in = 3'b001;
		pwrite_in = 1'b1;
		psel_in = 1'b1;
		penable_in = 1'b0 ;
		pwdata_in = cr2 ;
		//setup state
		
		@(negedge pclk)
		paddr_in = 3'b001;
		pwrite_in = 1'b1;
		psel_in = 1'b1;
		penable_in = 1'b1 ;
		pwdata_in = cr2 ;
		//access state
		
		@(negedge pclk)
		wait(pready_out)
		penable_in = 0 ;
		//idle state
///////////////////////////////////////////////////////////


		//br
		
		@(negedge pclk)
		psel_in = 1'b0; 
		
		@(negedge pclk)
		paddr_in = 3'b010;
		pwrite_in = 1'b1;
		psel_in = 1'b1;
		penable_in = 1'b0 ;
		pwdata_in = br ;
		//setup state
		
		@(negedge pclk)
		paddr_in = 3'b010;
		pwrite_in = 1'b1;
		psel_in = 1'b1;
		penable_in = 1'b1 ;
		pwdata_in = br ;
		//access state
		
		@(negedge pclk)
		wait(pready_out)
		penable_in = 0 ;
		//idle state
		end
	endtask
		
///////////////////////////////////////////////////////////	
		task write_data_reg(input [7:0] data_reg);
		begin
		//dr
		@(negedge pclk)
		paddr_in = 3'b101;
		pwrite_in = 1'b1;
		psel_in = 1'b1;
		penable_in = 1'b0 ;
		pwdata_in = data_reg ;
		//setup state
		
		@(negedge pclk)
		paddr_in = 3'b101;
		pwrite_in = 1'b1;
		psel_in = 1'b1;
		penable_in = 1'b1 ;
		pwdata_in = data_reg ;
		//access state
		
		@(negedge pclk)
		wait(pready_out)
		penable_in = 0 ;
		//idle state
	end
endtask


task read_registers(input [2:0] address);
	begin
		@(negedge pclk)
		paddr_in = address ;
		pwrite_in = 1'b0 ;
		psel_in = 1'b1;
		penable_in = 1'b0 ;
		//setup state
		
		@(negedge pclk)
		paddr_in = address ;
		pwrite_in = 1'b0 ;
		psel_in = 1'b1;
		penable_in = 1'b1 ;
		//access state
		
		@(negedge pclk)
		wait(pready_out)
		penable_in = 1'b0;
		//idle
	end
endtask

		task read_cr1;
		begin
			read_registers(3'b000);
		end
	endtask
	
	task read_cr2;
		begin
			read_registers(3'b001);
		end
	endtask
	
	task read_baud;
		begin
			read_registers(3'b010);
		end
	endtask
	
	task read_status;
		begin
			read_registers(3'b011);
		end
	endtask
	
	task read_data;
		begin
			read_registers(3'b101);
		end
	endtask

initial begin

		initialize();
		reset();
		ss_in=1'b0;
		recieve_data_in = 1'b1;
		tip_in = 1'b1;
		miso_data_in = 8'hFA;
		write_register(8'b01011101, 8'b00000000, 8'b00000001);
		write_data_reg(8'hAA); //8'b1010 1010
		recieve_data_in = 1'b1;
		read_cr1;
		read_cr2;
		read_baud;
		read_status;
		read_data;
		
		
		end

initial begin
#3000; 
$finish;
end
endmodule




