module spi_top_tb();
	reg pclk, presetn;
	reg [2:0] paddr;
	reg pwrite;
	reg psel, penable;
	reg [7:0] pwdata;
	reg miso;
	
	wire [7:0] pr_data;
	wire spi_interrupt_req;
	wire pready, pslverr;
	wire ss, sclk;
	wire mosi;
	
	
	spi_top DUT (.pclk(pclk), .presetn(presetn), .paddr(paddr), .pwrite(pwrite), .psel(psel), .penable(penable), .pwdata(pwdata), .miso(miso),
	             .pr_data(pr_data), .spi_interrupt_req(spi_interrupt_req), .pready(pready), .pslverr(pslverr), .ss(ss), .sclk(sclk),
	             .mosi(mosi));
	
	initial begin
		pclk = 0;
		forever #5 pclk = ~pclk;
	end
	
	task resetn();
		begin
			@(negedge pclk)
			presetn = 1'b0;
			@(negedge pclk)
			presetn = 1'b1;
		end
	endtask
	
	task initialize();
		begin
			pclk = 1'b0;
			presetn = 1'b0;
			paddr = 3'd0;
			pwrite = 1'b0;
			psel = 1'b1;
			penable = 1'b0;
			pwdata = 8'b0;
			miso = 1'b0;
		end
	endtask
	
	task write_registers(input [7:0] ctrl_reg1, ctrl_reg2, baud_reg);
		begin
			@(negedge pclk)
			psel = 1'b0;
			
			@(negedge pclk)
			paddr = 3'd0;
			pwrite = 1'b1;
			psel = 1'b1;
			penable = 1'b0;
			pwdata = ctrl_reg1;
			
			@(negedge pclk)
			paddr = 3'd0;
			pwrite = 1'b1;
			psel = 1'b1;
			penable = 1'b1;
			pwdata = ctrl_reg1;
			
			@(negedge pclk)
			wait(pready)
			penable = 1'b0;
			
			@(negedge pclk)
			psel = 1'b0;
			
			@(negedge pclk)
			paddr = 3'd1;
			pwrite = 1'b1;
			psel = 1'b1;
			penable = 1'b0;
			pwdata = ctrl_reg2;
			
			@(negedge pclk)
			paddr = 3'd1;
			pwrite = 1'b1;
			psel = 1'b1;
			penable = 1'b1;
			pwdata = ctrl_reg1;
			
			@(negedge pclk)
			wait(pready)
			penable = 1'b0;
			
			@(negedge pclk)
			psel = 1'b0;
			
			@(negedge pclk)
			paddr = 3'd2;
			pwrite = 1'b1;
			psel = 1'b1;
			penable = 1'b0;
			pwdata = baud_reg;
			
			@(negedge pclk)
			paddr = 3'd2;
			pwrite = 1'b1;
			psel = 1'b1;
			penable = 1'b1;
			pwdata = baud_reg;
			
			@(negedge pclk)
			wait(pready)
			penable = 1'b0;
		end
	endtask
	
	
	task write_data_reg(input [7:0] data_reg);
		begin
			@(negedge pclk)
			paddr = 3'd5;
			pwrite = 1'b1;
			psel = 1'b1;
			penable = 1'b0;
			pwdata = data_reg;
			
			@(negedge pclk)
			paddr = 3'd5;
			pwrite = 1'b1;
			psel = 1'b1;
			penable = 1'b1;
			pwdata = data_reg;
			
			@(negedge pclk)
			wait(pready)
			penable = 1'b0;
		end
	endtask
	
	
	task miso_data_neg_lsbfe0(input [7:0] data);
		begin : neg_msb
			integer i;
			miso = 1'b0;
			wait(~ss);
			for (i=7; i>=0; i=i-1) begin
				@(posedge sclk)
				miso = data[i];
			end
		end
	endtask
	
	task miso_data_pos_lsbfe(input [7:0] data);
		begin : pos_lsb
			integer j;
			miso = 1'b0;
			wait(~ss);
			for (j=0; j<=7; j=j+1) begin
				@(posedge sclk)
				miso = data[j];
			end
		end
	endtask
	
	
	task read_registers(input [2:0] addr);
		begin
			@(negedge pclk)
			paddr = addr;
			pwrite = 1'b0;
			psel = 1'b1;
			penable = 1'b0;
			
			@(negedge pclk)
			paddr = addr;
			pwrite = 1'b0;
			psel = 1'b1;
			penable = 1'b1;
			
			@(negedge pclk)
			wait(pready)
			penable = 1'b0;
		end
	endtask
	
	
	task read_cr1;
		begin
			read_registers(3'd0);
		end
	endtask
	
	task read_cr2;
		begin
			read_registers(3'd1);
		end
	endtask
	
	task read_baud;
		begin
			read_registers(3'd2);
		end
	endtask
	
	task read_status;
		begin
			read_registers(3'd3);
		end
	endtask
	
	task read_data;
		begin
			read_registers(3'd5);
		end
	endtask
	
	
	initial begin
		initialize;
		resetn;
		
		write_registers(8'b11111111, 8'b00000000, 8'b00000001);
		write_data_reg(8'hAA);
		
		miso_data_neg_lsbfe0(8'hFA);
		
		read_cr1;
		read_cr2;
		read_baud;
		read_status;
		read_data;
		
	end
	
	initial #5000 $finish;
	
	
endmodule