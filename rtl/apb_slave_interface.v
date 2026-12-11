module apb_slave_interface(pclk,preset_n,paddr_in,pwrite_in,psel_in,penable_in,pwdata_in,ss_in,miso_data_in,recieve_data_in,
			tip_in,pr_data_out,mstr_out,cpol_out,cpha_out,lsbfe_out,spiswai_out,sppr_out,spr_out,spi_interrupt_req_out,pready_out,
			pslverr_out,send_data_out,mosi_data_out,spi_mode_out);
	input pclk,preset_n,pwrite_in,psel_in,penable_in,ss_in,recieve_data_in,tip_in;
	input[2:0]paddr_in;
	input[7:0]pwdata_in ,miso_data_in;
	output mstr_out,cpol_out,cpha_out,lsbfe_out,spiswai_out,pready_out,pslverr_out;
	output reg spi_interrupt_req_out;
	output reg send_data_out;
	output[2:0]sppr_out,spr_out;  
	output reg [7:0]pr_data_out;
	output reg [1:0]spi_mode_out;
	output reg[7:0]mosi_data_out;
	wire write_enable,read_enable;
	wire sptef,modf,spif,spie,sptie,ssoe,spe,modfen;
	wire [7:0]spi_sr;
	reg[7:0]spi_cr1,spi_cr2,spi_br,spi_dr;
    parameter cr2_mask=8'b00011011; //10101111
    parameter br_mask=8'b01110111;//10111110
    parameter idle=3'b011;
    parameter setup=3'b100;
    parameter access=3'b101;
    parameter spi_run=2'b00;
    parameter spi_wait=2'b01;
    parameter spi_stop=2'b10;
    reg[2:0]state,next_state;
    reg [1:0]next_state_spi;
  
  //logic for apb slave inrterface

 always@(posedge pclk or negedge preset_n)
 begin
	 if(!preset_n)
		 state<=idle;
	 else
		 state<=next_state;
 end
always@(*)
begin
	case(state)
		idle:begin
			if(psel_in&&!penable_in)
				next_state=setup;
			else
				next_state=idle;
		end
		setup :
		begin
			if(psel_in&&penable_in)
				next_state=access;
			else if(psel_in&&!penable_in)
				next_state=setup;
			else
				next_state=idle;
		end
		access:
		begin
			if(psel_in)
				next_state=setup;
			else
				next_state=access;
		end
		default: next_state=idle;
	endcase
end


//logic for spi mode
 always@(posedge pclk or negedge preset_n)
 begin
	 if(!preset_n)
		 spi_mode_out<=spi_run;
	 else
		 spi_mode_out<=next_state_spi;
 end
always@(*)
begin
	next_state_spi=spi_run;
	case(next_state_spi)
		spi_run:begin
			if(!spe)
				next_state_spi=spi_wait;
		end
		spi_wait:
		begin
			if(spiswai_out)
				next_state_spi=spi_stop;
			else if(spe&&!spiswai_out)
				next_state_spi=spi_run;
			else
				next_state_spi=spi_wait;
		end
		spi_stop:
		begin
			if(!spiswai_out) next_state_spi=spi_wait;
			else if(spe) next_state_spi=spi_run;
			else next_state_spi=spi_stop;
		end
	endcase
end
  
//logic for control register1
always@(posedge pclk or negedge preset_n)
begin
	if(!preset_n)
		spi_cr1<=8'h04;
	else if(write_enable)
	begin
		if(paddr_in==3'b000)
			spi_cr1<=pwdata_in;
		else
			spi_cr1<=spi_cr1;
	end
	else
		   spi_cr1<=spi_cr1;
		
end

//logic for control register 2
always@(posedge pclk or negedge preset_n)
begin
	if(!preset_n)
		spi_cr2<=8'b0;
	else if(write_enable)
	begin
		if(paddr_in==3'b001)
			spi_cr2<=(pwdata_in&cr2_mask);
		else
			spi_cr2<=spi_cr2;
	end
	else 
		spi_cr2<=spi_cr2;
		
end

//logic for baud rate register
always@(posedge pclk or negedge preset_n)
begin
	if(!preset_n)
		spi_br<=8'h00;
	else if(write_enable)
	begin
		if(paddr_in==3'b010)
			spi_br<=(pwdata_in&br_mask);
		else
			spi_br<=spi_br;
	end
	else
		spi_br<=spi_br;
		
end

// logic for status register
assign spi_sr={spif,1'b0,sptef,modf,4'b0};


//logic for data register
always@(posedge pclk or negedge preset_n)
begin
	if(!preset_n)
		spi_dr<=8'b0;
	else if(write_enable)
	begin
		if(paddr_in==3'b101)
			spi_dr<=pwdata_in;
		else
			spi_dr<=spi_dr;
	end
	else if(!write_enable)
	begin
		if(((spi_mode_out==spi_run)||((spi_mode_out==spi_wait)&&!spiswai_out))&&(spi_dr!=miso_data_in)&&(spi_dr==pwdata_in))
			spi_dr<=8'b0;
		else if(((spi_mode_out==spi_run)||((spi_mode_out==spi_wait)&&!spiswai_out))&&recieve_data_in)
			spi_dr<=miso_data_in;
		else
			spi_dr<=spi_dr;
	end
end


//logic for send data
always@(posedge pclk or negedge preset_n)
begin
	if(!preset_n)
		send_data_out<=1'b0;
	else if(!write_enable)
	begin
		if(((spi_mode_out==spi_run)||((spi_mode_out==spi_wait)&&!spiswai_out))&&(spi_dr!=miso_data_in)&&(spi_dr==pwdata_in))
			send_data_out<=1'b1;
		else 
			send_data_out<=1'b0;
	end
	else
		send_data_out<=1'b0;
end


//logic for mosi data
always@(posedge pclk or negedge preset_n)
begin
	if(!preset_n)
		mosi_data_out<=8'h0;
	else if(!write_enable)
	begin
		if(((spi_mode_out==spi_run)||((spi_mode_out==spi_wait)&&!spiswai_out))&&(spi_dr!=miso_data_in)&&(spi_dr==pwdata_in))
			mosi_data_out<=spi_dr;
		else
			mosi_data_out<=mosi_data_out;
	end
	else
		mosi_data_out<=mosi_data_out;
end
   
   
//logic for pr_data
always@(*)
begin
	if(read_enable)
	begin
		case(paddr_in)
			3'b000:pr_data_out=spi_cr1;
			3'b001:pr_data_out=spi_cr2;
			3'b010:pr_data_out=spi_br;
			3'b011:pr_data_out=spi_sr;
			3'b101:pr_data_out=spi_dr;
			default:pr_data_out=8'b0;
		endcase
	end
	else
		pr_data_out=8'b0;
end


//logic for spi interrupt request
always@(*)
begin
	if(~((!spie)&&(!sptie)))
	begin
		if((!sptie)&&(spie))
			spi_interrupt_req_out=(spif||modf);
		else 
		begin
			if((!spie)&&(sptie))
				spi_interrupt_req_out=sptef;
			else
				spi_interrupt_req_out=(spif||modf||sptef);
		end
	end
	else
		spi_interrupt_req_out=1'b0;
end


// logic for assigns
assign sptef=(spi_dr==8'b0)? 1'b1:1'b0;
assign spif=(spi_dr!=8'b0)? 1'b1:1'b0;
assign modf= !ss_in && !ssoe && mstr_out && modfen ;
assign spiswai_out=spi_cr2[1];
assign sppr_out=spi_br[6:4];
assign spr_out=spi_br[2:0];
assign ssoe=spi_cr1[1];
assign mstr_out=spi_cr1[4];
assign cpol_out=spi_cr1[3];
assign cpha_out=spi_cr1[2];
assign lsbfe_out=spi_cr1[0];
assign spie=spi_cr1[7];
assign spe=spi_cr1[6];
assign sptie=spi_cr1[5];
assign modfen=spi_cr2[4];
assign pslverr_out=(state==access)?(~tip_in):1'b0;
assign pready_out=(state==access)?1'b1:1'b0;
assign write_enable=((pwrite_in)&&(state==access))?1'b1:1'b0;
assign read_enable=((~pwrite_in)&&(state==access))?1'b1:1'b0;



endmodule