module Baud_Rate_Generator_block(
    pclk, ss, P_aalreset, sppr, spr, cpol, cpha, spiswai, spi_mode_i,
    sclk_o, BaudRateDivisor,
    miso_sample_on_sclk_rising_o, miso_sample_on_sclk_falling_o,
    mosi_update_on_sclk_rising_o, mosi_update_on_sclk_falling_o
);

input pclk;
input ss;
input P_aalreset;
input [2:0] sppr, spr;
input cpol, cpha, spiswai;
input [1:0] spi_mode_i;

// P_aalreset is active low: setting it to 0 resets this block.

output [11:0] BaudRateDivisor;
output reg sclk_o;

// These are one-PCLK-cycle enable flags, not separate SCLK clocks.
output reg miso_sample_on_sclk_rising_o;
output reg miso_sample_on_sclk_falling_o;
output reg mosi_update_on_sclk_rising_o;
output reg mosi_update_on_sclk_falling_o;

parameter [1:0] RUN  = 2'b00;
parameter [1:0] WAIT = 2'b01;
parameter [1:0] STOP = 2'b10;

reg [10:0] count;
wire transfer_active;
wire pre_sclk_o;

// The divisor is the number of PCLK cycles in one complete SCLK period.
assign BaudRateDivisor = (sppr + 1) * (2 ** (spr + 1));

// SPI clock rests at CPOL when no transfer is active.
assign pre_sclk_o = cpol;

// ss is active low. SPI runs in RUN, or in WAIT when spiswai is not set.
assign transfer_active = !ss &&
                         ((spi_mode_i == RUN) ||
                          ((spi_mode_i == WAIT) && !spiswai));

// Count PCLK cycles, then toggle SCLK after half of the divisor.
always @(posedge pclk or negedge P_aalreset)
	begin
		if (!P_aalreset)
			begin
				count  <= 11'd0; // Eleven zero bits: 00000000000.
				sclk_o <= pre_sclk_o;
			end 
		else if (transfer_active) 
			begin
				if (count == ((BaudRateDivisor / 2) - 1)) 
					begin
						sclk_o <= ~sclk_o;
						count  <= 11'd0;
					end 
				else 
					begin
						count <= count + 1'b1;
					end
			end 
		else 
			begin
				// Restart the divider and return SCLK to its idle level.
				count  <= 11'd0;
				sclk_o <= pre_sclk_o;
			end
	end

// MISO carries receive data from the SPI slave to the master.
// Pulse its sample flag when the selected SCLK edge is reached.
// Modes 0 and 3 (CPOL = CPHA) sample on rising SCLK edges.
// Modes 1 and 2 (CPOL != CPHA) sample on falling SCLK edges.


always @(posedge pclk or negedge P_aalreset) begin
    if (!P_aalreset) begin
        miso_sample_on_sclk_rising_o  <= 1'b0;
        miso_sample_on_sclk_falling_o <= 1'b0;
    end else begin
        // Clear the flags each cycle so any asserted flag lasts one PCLK.
        miso_sample_on_sclk_rising_o  <= 1'b0;
        miso_sample_on_sclk_falling_o <= 1'b0;

        if (transfer_active &&
            (count == ((BaudRateDivisor / 2) - 1))) begin
            // Before a rising edge, SCLK is still low (0).
            if ((cpol == cpha) && (sclk_o == 1'b0))
                miso_sample_on_sclk_rising_o <= 1'b1;

            // Before a falling edge, SCLK is still high (1).
            if ((cpol != cpha) && (sclk_o == 1'b1))
                miso_sample_on_sclk_falling_o <= 1'b1;
        end
    end
end

// MOSI carries send data from the SPI master to the slave.
// Pulse its update flag on the SCLK edge opposite the MISO sample edge.
// Modes 1 and 2 update MOSI on rising edges; modes 0 and 3 update on falling.
always @(posedge pclk or negedge P_aalreset) 
	begin
		if (!P_aalreset) 
			begin
				mosi_update_on_sclk_rising_o  <= 1'b0;
				mosi_update_on_sclk_falling_o <= 1'b0;
			end 
		else 
			begin
				// Clear the flags each cycle so any asserted flag lasts one PCLK.
				mosi_update_on_sclk_rising_o  <= 1'b0;
				mosi_update_on_sclk_falling_o <= 1'b0;

				if (transfer_active && (count == ((BaudRateDivisor / 2) - 1))) 
					begin
						// change MOSI on a rising SCLK edge.
						// Before a rising edge, SCLK is still low (0).
						if ((cpol != cpha) && (sclk_o == 1'b0))
							mosi_update_on_sclk_rising_o <= 1'b1;


						// change MOSI on a falling SCLK edge.
						// Before a falling edge, SCLK is still high (1).
						if ((cpol == cpha) && (sclk_o == 1'b1))
							mosi_update_on_sclk_falling_o <= 1'b1;
					end
			end
	end

endmodule


 end 
 
 // close the existing MISO timing always block

// Update MOSI on the edge opposite the MISO sample edge.
// The first MOSI bit must be loaded by the transmit shifter before its
// first sample edge, especially when CPHA is 0.

// MOSI carries send data from the SPI master to the slave.
// Pulse its update flag on the SCLK edge opposite the MISO sample edge.
// Modes 1 and 2 update MOSI on rising edges; modes 0 and 3 update on falling.

	// CPOL != CPHA selects SPI modes 1 and 2: 
		// MISO is sampled on the falling SCLK edge.
		// Sample receive data from the slave on the falling SCLK edge.
		// Before SCLK changes from 1 to 0 (a falling edge), its current value is 1.
        // This condition detects that edge so the receiver can sample MISO.
		