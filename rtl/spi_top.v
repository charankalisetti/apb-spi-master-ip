module spi_top(pclk,presetn,paddr,pwrite,psel,penable,pwdata,miso,ss,sclk,spi_interrupt_req,mosi,pr_data,pready,pslverr);
 
	input pclk,presetn,pwrite,psel,penable,miso;
	input [2:0] paddr;
	input [7:0] pwdata;
 
	output ss,sclk,spi_interrupt_req,pready,pslverr;
	output mosi;
	output [7:0] pr_data;
 
	// internal connections
	wire spi_swai,cpol,cpha,rcv_data,send_data,lsbfe;
	wire tip,mstr;
	wire [2:0] sppr,spr;
	wire [1:0] spi_mode;
	wire miso_sample_on_sclk_rising;
	wire miso_sample_on_sclk_falling;
	wire mosi_update_on_sclk_rising;
	wire mosi_update_on_sclk_falling;
	wire [11:0] brd;
	wire [7:0] data_mosi;
	wire [7:0] data_miso;
 
	// baud rate generator (sclk and 4 flags)
	Baud_Rate_Generator_block blk1 (
		.pclk(pclk),
		.P_aalreset(presetn),
		.spi_mode_i(spi_mode),
		.spiswai(spi_swai),
		.sppr(sppr),
		.spr(spr),
		.cpol(cpol),
		.cpha(cpha),
		.ss(ss),
		.sclk_o(sclk),
		.miso_sample_on_sclk_rising_o(miso_sample_on_sclk_rising),
		.miso_sample_on_sclk_falling_o(miso_sample_on_sclk_falling),
		.mosi_update_on_sclk_rising_o(mosi_update_on_sclk_rising),
		.mosi_update_on_sclk_falling_o(mosi_update_on_sclk_falling),
		.BaudRateDivisor(brd)
	);
 
	// shift register (MOSI send / MISO receive)
	shift_register blk2 (
		.pclk(pclk),
		.P_aalreset(presetn),
		.ss(ss),
		.send_data_in(send_data),
		.lsbfe_in(lsbfe),
		.cpha(cpha),
		.cpol(cpol),
		.mosi_update_on_sclk_rising_i(mosi_update_on_sclk_rising),
		.mosi_update_on_sclk_falling_i(mosi_update_on_sclk_falling),
		.miso_sample_on_sclk_rising_i(miso_sample_on_sclk_rising),
		.miso_sample_on_sclk_falling_i(miso_sample_on_sclk_falling),
		.data_miso_in(data_mosi),
		.miso_in(miso),
		.receive_data_in(rcv_data),
		.mosi_out(mosi),
		.data_miso_out(data_miso)
	);
 
	// slave select 
	spi_slave_control_select blk3 (
		.Pclk(pclk),
		.Preset_n(presetn),
		.mstr_in(mstr),
		.spiswai_in(spi_swai),
		.spi_mode_in(spi_mode),
		.send_data_in(send_data),
		.BaudRateDivisor(brd),
		.receive_data_out(rcv_data),
		.ss(ss),
		.tip_out(tip)
	);
 
	// APB slave interface (initialize 5 registers)
	apb_slave_interface blk4 (
		.pclk(pclk),
		.P_aalreset(presetn),
		.paddr_in(paddr),
		.pwrite_in(pwrite),
		.psel_in(psel),
		.penable_in(penable),
		.pwdata_in(pwdata),
		.ss(ss),
		.miso_data_in(data_miso),
		.recieve_data_in(rcv_data),
		.tip_in(tip),
		.pr_data_out(pr_data),
		.mstr_out(mstr),
		.cpol_out(cpol),
		.cpha_out(cpha),
		.lsbfe_out(lsbfe),
		.spiswai_out(spi_swai),
		.sppr_out(sppr),
		.spr_out(spr),
		.spi_interrupt_req_out(spi_interrupt_req),
		.pready_out(pready),
		.pslverr_out(pslverr),
		.send_data_out(send_data),
		.mosi_data_out(data_mosi),
		.spi_mode_out(spi_mode)
	);
 
endmodule
