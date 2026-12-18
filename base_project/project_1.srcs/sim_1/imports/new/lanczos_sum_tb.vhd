 ----------------------------------------------------------------------------------
 -- Company: 
 -- Engineer: 
 -- 
 -- Create Date: 10/27/2026 03:51:21 PM
 -- Design Name: 
 -- Module Name: frame_row_buffer - Behavioral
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
use work.pixel_data_type_copy.all;
use std.env.finish;

-- Uncomment the following library declaration if using
-- arithmetic functions with Signed or Unsigned values
use IEEE.NUMERIC_STD.ALL;

-- Uncomment the following library declaration if instantiating
-- any Xilinx leaf cells in this code.
--library UNISIM;
--use UNISIM.VComponents.all;

entity lanczos_sum_tb is
-- port();
end lanczos_sum_tb;

architecture Behavioral of lanczos_sum_tb is
	constant CLK_PERIOD : time := 6.734 ns;
	constant RED : integer := 0;
	constant GREEN : integer := 1;
	constant BLUE : integer := 2;
	constant RGB_BITS : integer := 8;
	constant LANCZOS_DIAMETER : integer := 6;
	signal frame_row_modulo_end : integer range 0 to LANCZOS_DIAMETER-1; --frame buffer wraps around on rows to avoid shifting rows with thousand+ elements
	signal curr_row : integer;
	signal frame_col_modulo_end : integer range 0 to LANCZOS_DIAMETER-1;
	signal out_row_index, out_col_index : integer range 0 to 5;
	signal frame_rows : display_pixels(0 to LANCZOS_DIAMETER-1)(0 to LANCZOS_DIAMETER-1) := (others => (others => (others => (others => '0'))));
	signal result_R, result_G, result_B : std_logic_vector(RGB_BITS -1 downto 0);
	signal frame_rows_en : std_logic_vector(0 to LANCZOS_DIAMETER-1);
	signal frame_cols_en : std_logic_vector(0 to LANCZOS_DIAMETER-1);
	signal clk : std_logic := '0';

begin
	lanczos_sum_inst: entity work.lanczos_sum
	generic map (
	  LANCZOS_DIAMETER     =>  LANCZOS_DIAMETER,
	  is_buffer_transposed => '0'
	)
	port map (
	  clk => clk,
	  frame_rows_en        => frame_rows_en,
	  frame_row_modulo_end => frame_row_modulo_end,
	  frame_cols_en        => frame_cols_en,
	  frame_col_modulo_end => frame_col_modulo_end,
	  out_row_index        => out_row_index,
	  out_col_index        => out_col_index,
	  frame_rows           => frame_rows,
	  result_R             => result_R,
	  result_G             => result_G,
	  result_B             => result_B
	);

	CLK_PROCESS : process
	begin
		clk <= '0';
		wait for CLK_PERIOD / 2;
		clk <= '1';
		wait for CLK_PERIOD / 2;
	end process;

	test_process : process
	begin
		for i in 0 to LANCZOS_DIAMETER-1 loop
			for j in 0 to LANCZOS_DIAMETER-1 loop
				frame_rows(i)(j)(RED)   <= std_logic_vector(to_unsigned(100, RGB_BITS));
				frame_rows(i)(j)(GREEN) <= std_logic_vector(to_unsigned(100, RGB_BITS));
				frame_rows(i)(j)(BLUE)  <= std_logic_vector(to_unsigned(100, RGB_BITS));
			end loop;
		end loop;
-------------------------------------------
		for i in 0 to 10 loop
				case i is
					when 0=>
						frame_row_modulo_end <= 2;
						frame_rows_en <= (0 to 2 => '1', others => '0');
						out_row_index <= 5;
					when 1=>
						frame_row_modulo_end <= 3;
						frame_rows_en <= (0 to 3 => '1', others => '0');
						out_row_index <= 3;
					when 2=>
						frame_row_modulo_end <= 4;
						frame_rows_en <= (0 to 4 => '1', others => '0');
						out_row_index <= 1;
					when 3=>
						frame_row_modulo_end <= 4;
						frame_rows_en <= (0 to 4 => '1', others => '0');
						out_row_index <= 5;
					when 4=>
						frame_row_modulo_end <= 5;
						frame_rows_en <= (0 to 5 => '1', others => '0');
						out_row_index <= 3;
					when 5=>
						frame_row_modulo_end <= 0;
						frame_rows_en <= (others => '1');
						out_row_index <= 1;
					when 6=>
						frame_row_modulo_end <= 0;
						frame_rows_en <= (others => '1');
						out_row_index <= 5;
					when 7=>
						frame_row_modulo_end <= 1;
						frame_rows_en <= (others => '1');
						out_row_index <= 3;
					when 8=>
						frame_row_modulo_end <= 2;
						frame_rows_en <= (others => '1');
						out_row_index <= 1;
					when 9=>
						frame_row_modulo_end <= 2;
						frame_rows_en <= (others => '1');
						out_row_index <= 5;
					when 10=>
						frame_row_modulo_end <= 3;
						frame_rows_en <= (others => '1');
						out_row_index <= 3;

					when others =>

				end case;
			for j in 0 to 10 loop
				case j is
					when 0=>
						frame_col_modulo_end <= 2;
						frame_cols_en <= (0 to 2 => '1', others => '0');
						out_col_index <= 5;
					when 1=>
						frame_col_modulo_end <= 3;
						frame_cols_en <= (0 to 3 => '1', others => '0');
						out_col_index <= 3;
					when 2=>
						frame_col_modulo_end <= 4;
						frame_cols_en <= (0 to 4 => '1', others => '0');
						out_col_index <= 1;
					when 3=>
						frame_col_modulo_end <= 4;
						frame_cols_en <= (0 to 4 => '1', others => '0');
						out_col_index <= 5;
					when 4=>
						frame_col_modulo_end <= 5;
						frame_cols_en <= (0 to 5 => '1', others => '0');
						out_col_index <= 3;
					when 5=>
						frame_col_modulo_end <= 0;
						frame_cols_en <= (others => '1');
						out_col_index <= 1;
					when 6=>
						frame_col_modulo_end <= 0;
						frame_cols_en <= (others => '1');
						out_col_index <= 5;
					when 7=>
						frame_col_modulo_end <= 1;
						frame_cols_en <= (others => '1');
						out_col_index <= 3;
					when 8=>
						frame_col_modulo_end <= 2;
						frame_cols_en <= (others => '1');
						out_col_index <= 1;
					when 9=>
						frame_col_modulo_end <= 2;
						frame_cols_en <= (others => '1');
						out_col_index <= 5;
					when 10=>
						frame_col_modulo_end <= 3;
						frame_cols_en <= (others => '1');
						out_col_index <= 3;
					when others =>
				end case;
				wait for CLK_PERIOD;
			end loop;
		end loop;
		wait for CLK_PERIOD * 10;
		finish;
	end process;
	
end Behavioral;