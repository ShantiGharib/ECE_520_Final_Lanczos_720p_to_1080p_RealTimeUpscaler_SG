----------------------------------------------------------------------------------
-- Company: 
-- Engineer: 
-- 
-- Create Date: 12/02/2026 11:36:03 AM
-- Design Name: 
-- Module Name: frame_buffer_tb - Behavioral
-- Project Name: 
-- Target Devices: 
-- Tool Versions: 
-- Description: 
-- 
-- Dependencies: 
-- 
-- Revision:
-- Revision 0.01 - File Created
-- Additional Comments:
-- 
----------------------------------------------------------------------------------


library IEEE;
use IEEE.STD_LOGIC_1164.ALL;
use std.env.finish;
-- Uncomment the following library declaration if using
-- arithmetic functions with Signed or Unsigned values
--use IEEE.NUMERIC_STD.ALL;

-- Uncomment the following library declaration if instantiating
-- any Xilinx leaf cells in this code.
--library UNISIM;
--use UNISIM.VComponents.all;

entity frame_buffer_tb is
--  Port ( );
end frame_buffer_tb;

architecture Behavioral of frame_buffer_tb is
	constant CLK_1080_PERIOD : time := 6.734 ns;
	signal clk_1080 : std_logic := '0';
	constant CLK_720_PERIOD : time := CLK_1080_PERIOD * 2;
	signal clk_720 : std_logic := '0';
	signal rst : std_logic := '0';
	signal incoming_pixel : std_logic_vector(23 downto 0);
	signal vid_pVDE_in    : std_logic := '1';
	signal vid_pVDE_out, vid_pHSync_out, vid_pVSync_out : std_logic;
	signal outgoing_pixel : std_logic_vector(23 downto 0);
begin

	frame_row_buffer_inst: entity work.frame_row_buffer
	port map (
	  clk_read       => clk_1080,
	  clk_write      => clk_720,
	  rst            => rst,
	  incoming_pixel => incoming_pixel,
	  vid_pVDE_in    => vid_pVDE_in,
	  vid_pVDE_out   => vid_pVDE_out,
	  vid_pHSync_out => vid_pHSync_out,
	  vid_pVSync_out => vid_pVSync_out,
	  outgoing_pixel => outgoing_pixel
	);

	CLK_PROCESS : process
  	begin
		for i in 0 to 1 loop
			for j in 0 to 1 loop
				wait for CLK_1080_PERIOD / 2;
				clk_1080 <= not clk_1080;
			end loop;
			clk_720 <= not clk_720;
		end loop;
  	end process;

	test_process : process
		constant curr_row : integer := 0;
		constant curr_col : integer := 0;
		constant MAX_ROW : integer := 720-1;
		constant MAX_COL : integer := 1280-1;
		constant COL_BLANKING_COUNT : integer := 270-1;
		constant ROW_BLANKING_COUNT : integer := 30 * (COL_BLANKING_COUNT + 1) + COL_BLANKING_COUNT; 
	begin
        for k in 0 to 1 loop
            for i in 0 to (MAX_COL - curr_col)/2 loop
                incoming_pixel <= 24x"FFAE59";
                wait until rising_edge(clk_720);
                wait for 100 ps;
                incoming_pixel <= 24x"AE19CD";
                wait until rising_edge(clk_720);
                wait for 100 ps;
            end loop;
            
            vid_pVDE_in <= '0';
            for i in 0 to COL_BLANKING_COUNT loop
                wait until rising_edge(clk_720);
                wait for 100 ps;
            end loop;
            
            for j in curr_row + 1 to MAX_ROW loop
                vid_pVDE_in <= '1';
                for i in 0 to MAX_COL / 2 loop
                    incoming_pixel <= 24x"FFAE59";
                    wait until rising_edge(clk_720);
                    wait for 100 ps;
                    incoming_pixel <= 24x"AE19CD";
                    wait until rising_edge(clk_720);
                    wait for 100 ps;
                end loop;
                
                vid_pVDE_in <= '0';
                for i in 0 to COL_BLANKING_COUNT loop
                    wait until rising_edge(clk_720);
                    wait for 100 ps;
                end loop;
            end loop;
            
            for j in 0 to ROW_BLANKING_COUNT loop
                wait until rising_edge(clk_720);
                wait for 100 ps;
            end loop;
            
            vid_pVDE_in <= '1';
            wait until rising_edge(clk_720);
            wait for 100 ps;
        end loop;
        
        wait for 64 us;
        finish;
	end process;

end Behavioral;
