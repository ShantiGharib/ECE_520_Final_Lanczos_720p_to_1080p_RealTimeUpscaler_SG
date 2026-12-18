`timescale 1 ns / 1 ps
`define CLK_PERIOD 8 //ns
`define HDMI_CLK_PERIOD 1.3468013468 //ns
//////////////////////////////////////////////////////////////////////////////////
// Company: 
// Engineer: 
// 
// Create Date: 11/02/2026 09:46:43 AM
// Design Name: 
// Module Name: tb
// Project Name: 
// Target Devices: 
// Tool Versions: 
// Description: 
// 
// Dependencies: 
// 
// Revision:
// Revision 0.01 - File Created
// Additional Comments:
// 
//////////////////////////////////////////////////////////////////////////////////


module tb();

  reg hdmi_in_clk_n;
  reg hdmi_in_clk_p;
  reg [2:0]hdmi_in_data_n;
  reg [2:0]hdmi_in_data_p;
  reg pRst_n;
  reg powered_off;
  reg reset_rtl;
  reg sys_clock;
  reg Tx_HPD;
  wire hdmi_in_ddc_scl_io;
  wire hdmi_in_ddc_sda_io;
  
  wire hdmi_out_clk_n;
  wire hdmi_out_clk_p;
  wire [2:0]hdmi_out_data_n;
  wire [2:0]hdmi_out_data_p;
  
  wire Rx_HPD;
  wire aPixelClkLckd_out;
  wire locked_out;
  wire pLocked_out;
  wire pRst_n_out;
  wire powered_off_out;
  wire reset_rtl_out;
  
  assign hdmi_in_ddc_scl_io = 'bz;
  assign hdmi_in_ddc_sda_io = 'bz;
  
  design_1_wrapper design_inst_tb
   (Rx_HPD,
    Tx_HPD,
    aPixelClkLckd_out,
    hdmi_in_clk_n,
    hdmi_in_clk_p,
    hdmi_in_data_n,
    hdmi_in_data_p,
    hdmi_in_ddc_scl_io,
    hdmi_in_ddc_sda_io,
    hdmi_out_clk_n,
    hdmi_out_clk_p,
    hdmi_out_data_n,
    hdmi_out_data_p,
    locked_out,
    pLocked_out,
    pRst_n,
    pRst_n_out,
    powered_off,
    powered_off_out,
    reset_rtl,
    reset_rtl_out,
    sys_clock);
    
    
    always begin
        sys_clock = 0;
        forever begin
			#(`CLK_PERIOD/2) sys_clock = ~sys_clock;
		end
    end

	always begin
		hdmi_in_clk_p = 0;
		hdmi_in_clk_n = 1;
		forever begin
			#(`HDMI_CLK_PERIOD/2) hdmi_in_clk_p <= ~hdmi_in_clk_p;
			#(`HDMI_CLK_PERIOD/2) hdmi_in_clk_n <= ~hdmi_in_clk_n;
		end
	end
    
	task rgb_to_TMDS;
		input [7:0] color; 
		inout integer accum_disparity;
		output [9:0] color_out;
		//Choose XNOR if there are more than four ones, 
		//or exactly four ones and d[0] == 0. Otherwise choose XOR
		//Set q_m[0] = d[0].
		//For bits 1 through 7, combine the input bit with the previously generated bit using the chosen operation
		//Set q_m[8] = 0 for XNOR or 1 for XOR
		integer ones;
		integer new_disparity1;
		integer new_disparity2;
		integer i;
		begin
			ones = 0;
			for (i = 0; i < 8; i = i + 1) begin
				if (color[i] == 0) begin
					ones = ones + 1;
				end
			end

			if (ones > 4 || (ones == 4 && color[0] != 1)) begin
				color_out[8] = 0;
			end else begin
				color_out[8] = 1;
			end

			color_out[0] = color[0];
			ones = (color_out[0] == 1) ? 1 : 0;
			for (i = 1; i < 8; i = i + 1) begin
				if (color_out[8]) begin
					color_out[i] = (color[i] ^ color_out[i-1]);
				end else begin
					color_out[i] = ~(color[i] ^ color_out[i-1]);
				end
				ones = ones + ((color_out[i] == 1) ? 1 : 0);
			end

			new_disparity1 = accum_disparity + (2*ones - 8 + (color_out[8] == 1 ? 1 : -1)); //normal
			new_disparity2 = accum_disparity + (7 - 2*ones + (color_out[8] == 1 ? 1 : -1)); //invert

			if ((new_disparity1 < 0 ? -new_disparity1 : new_disparity1) <= (new_disparity2 < 0 ? -new_disparity2 : new_disparity2)) begin
				accum_disparity = new_disparity1;
				color_out[9] = 0;
			end else begin
				accum_disparity = new_disparity2;
				color_out[9] = 1;
				color_out[7:0] = ~color_out[7:0];
			end
		end
	endtask

    task transmit_pixel;
        input [7:0] red, green, blue;
		inout integer red_disparity, green_disparity, blue_disparity;
		reg [9:0] red_TMDS, green_TMDS, blue_TMDS;
        integer i;
        begin
			rgb_to_TMDS(red  ,   red_disparity,   red_TMDS);
			rgb_to_TMDS(green, green_disparity, green_TMDS);
			rgb_to_TMDS(blue ,  blue_disparity,  blue_TMDS);
            
			for (i = 0; i < 10; i = i + 1) begin
                @(posedge hdmi_in_clk_p)
				hdmi_in_data_p <= { red_TMDS[i],  green_TMDS[i],  blue_TMDS[i]};
				hdmi_in_data_n <= {~red_TMDS[i], ~green_TMDS[i], ~blue_TMDS[i]};
				@(negedge hdmi_in_clk_p);
            end
        end
    endtask

    task collect_pixel;
        output [7:0] red, green, blue;
		reg [1:0] red_flags, green_flags, blue_flags;
        integer i;
        begin
            for (i = 0; i < 8; i = i + 1) begin
                @(posedge hdmi_in_clk_p)
				{red[i], green[i], blue[i]} <= hdmi_in_data_p;
				@(negedge hdmi_in_clk_p);
            end

            for (i = 8; i < 10; i = i + 1) begin
                @(posedge hdmi_in_clk_p)
				{red_flags[8-i], green_flags[8-i], blue_flags[8-i]} <= hdmi_in_data_p;
				@(negedge hdmi_in_clk_p);
            end


			if (red_flags[1] == 1) begin
				red = ~red;
			end

			if (green_flags[1] == 1) begin
				green = ~green;
			end
			
			if (blue_flags[1] == 1) begin
				blue = ~blue;
			end


			if (red_flags[0] == 1) begin //xor
				//[1] 		= [0] ^ [1'orig]
				//[1] ^ [0] = [0] ^ [0] ^ [1'orig] = [1'orig]

				//[2] 		= [1] ^ [2'orig]
				//[2] ^ [1] = [1] ^ [1] ^ [2'orig] = [2'orig]
				red[7:1] = red[7:1] ^ red[6:0];
			end else begin
				red[7:1] = ~(red[7:1] ^ red[6:0]);
			end

			if (green_flags[0] == 1) begin //xor
				green[7:1] = green[7:1] ^ green[6:0];
			end else begin
				green[7:1] = ~(green[7:1] ^ green[6:0]);
			end
			
			if (blue_flags[0] == 1) begin //xor
				blue[7:1] = blue[7:1] ^ blue[6:0];
			end else begin
				blue[7:1] = ~(blue[7:1] ^ blue[6:0]);
			end
        end
    endtask

	task send_blanking_columns;
		integer i;
		integer d;
		begin
		d = 0;
			for (i = 0; i < 370; i = i + 1) begin
				transmit_pixel(8'b0, 8'b0, 8'b0, d, d, d);
			end
		end
	endtask

	task send_blanking_rows;
		integer j, d, i;
		begin
		    d = 0;
			for (j = 0; j < 30; j = j + 1) begin
				for (i = 0; i < 1280; i = i + 1) begin
					transmit_pixel(8'b0, 8'b0, 8'b0, d, d, d);
				end
				send_blanking_columns();
			end
		end
	endtask
	
	task send_frame_of_solid_color;
		input [7:0] red, green, blue;
		integer j, i;
		inout integer red_disparity, green_disparity, blue_disparity;
		begin
			for (j = 0; j < 720; j = j + 1) begin
				for (i = 0; i < 1280; i = i + 1) begin
					transmit_pixel(red, green, blue, red_disparity, green_disparity, blue_disparity);
				end
				send_blanking_columns();
			end
			send_blanking_rows();
		end
	endtask

	integer curr_frame, red_disparity, green_disparity, blue_disparity;
	reg in_function_bit;
	initial
	begin
	    Tx_HPD = 'b1;
		pRst_n = 0;
		powered_off = 0;
		reset_rtl   = 0;
        red_disparity = 0;
        green_disparity = 0;
        blue_disparity = 0;
        in_function_bit = 'b0;
		@(posedge locked_out);
		#(`CLK_PERIOD * 5) pRst_n = 1;;
		//lets send 1 second of frames. 20 frames of red, 20 frames of green, then 20 frames of blue
		for (curr_frame = 0; curr_frame < 20; curr_frame = curr_frame + 1) begin
		    in_function_bit = 'b1;
			send_frame_of_solid_color(255, 0, 0, red_disparity, green_disparity, blue_disparity);
			in_function_bit = 'b0;
		end
		for (curr_frame = 0; curr_frame < 20; curr_frame = curr_frame + 1) begin
		    in_function_bit = 'b1;
			send_frame_of_solid_color(0, 255, 0, red_disparity, green_disparity, blue_disparity);
			in_function_bit = 'b0;
		end
		for (curr_frame = 0; curr_frame < 20; curr_frame = curr_frame + 1) begin
		    in_function_bit = 'b1;
			send_frame_of_solid_color(0, 0, 255, red_disparity, green_disparity, blue_disparity);
			in_function_bit = 'b0;
		end
		
		$finish;
	end

    
endmodule
