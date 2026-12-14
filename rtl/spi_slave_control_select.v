module spi_slave_control_select (
		input Pclk, Preset_n,
		input mstr_in,
		input spiswai_in,
		input [1:0]spi_mode_in,
		input send_data_in,
		input [11:0]BaudRateDivisor,
		output reg receive_data_out,
		output reg ss,
		output tip_out );
		
		wire [15:0] target;
		reg [15:0] count ;
		assign tip_out = ~ss ;
		reg rcv ;
		assign target = 4'd8 * BaudRateDivisor ;
		

    always @(posedge Pclk or negedge Preset_n) begin
        if (!Preset_n) begin
            ss               <= 1'b1;
            count            <= 16'hffff;
            rcv              <= 1'b0;
            receive_data_out <= 1'b0;
        end else begin
            receive_data_out <= rcv;

            // Default to idle; active-transfer conditions override these values.
            ss    <= 1'b1;
            count <= 16'hffff;
            rcv   <= 1'b0;

            if (mstr_in && ((spi_mode_in == 2'b00) ||
                            (!spiswai_in && (spi_mode_in == 2'b01)))) begin
                if (send_data_in) begin
                    // Start flag only: ss selects the peripheral; MOSI carries the byte.
                    ss    <= 1'b0;
                    count <= 16'b0;
                end else if (count <= target - 1'b1) begin
                    // Keep counting until the byte-transfer target is reached.
                    count <= count + 1'b1;
                    ss    <= 1'b0;

                    // At target-1, count becomes target; the next Pclk ends selection.
                    if (count == target - 1'b1)
                        rcv <= 1'b1;
                end
            end
        end
    end
endmodule





