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

entity buffer_ram_interfacer_tb is
-- port();
end buffer_ram_interfacer_tb;

architecture Behavioral of buffer_ram_interfacer_tb is
	constant CLK_PERIOD : time := 6734 ps;
	signal clk : std_logic := '0';
	signal target_row, target_col : integer := 0;
	type slv_vector is array(natural range<>) of std_logic_vector;
	constant BUFFER_WORD_LEN : integer := 144;
	constant RAM_DEPTH       : integer := 1280;
	constant RAM_WORD_LEN    : integer := 168;
	constant BITS_PER_VAL    : integer := 24;
	signal ram_addr : std_logic_vector(ceil_log2(RAM_DEPTH)-1 downto 0) := (others => '0');
	signal ram_en   : std_logic;
	signal ram_dout : std_logic_vector(RAM_WORD_LEN-1 downto 0);
	signal dout     : std_logic_vector(0 to BUFFER_WORD_LEN-1) := (others => '0');
begin

	clk_process : process
	begin
		wait for CLK_PERIOD / 2;
		clk <= '0';
		wait for CLK_PERIOD / 2;
		clk <= '1';
	end process;

	ram_emu_process : process(clk)
		constant memory : slv_vector(0 to 25)(RAM_WORD_LEN-1 downto 0) := (
			168x"AF09FFBFF1FFCF6F7FFFDFFF8FFFEFFF8FF2FF9FFE",
			168x"AF09FFBFF1FFCF6F7FFFDFFF8FFFEFFF8FF2FF9FFE",
			168x"AF09FFBFF1FFCF6F7FFFDFFF8FFFEFFF8FF2FF9FFE",
			168x"AF09FFBFF1FFCF6F7FFFDFFF8FFFEFFF8FF2FF9FFE",
			168x"AF09FFBFF1FFCF6F7FFFDFFF8FFFEFFF8FF2FF9FFE",
			--a=65, e =69, f, g, h, i = 73, j, k = 75, o=79,p,q,r=82,s,t=84
			168x"434F5252454354205049434B8FFFEFFF8FF2FF9FFE",
			168x"AF09FFBFF1FFCF6F7FFFDFFF8FFFEFFF8FF2FF9FFE",
			168x"AF09FFBFF1FFCF6F7FFFDFFF8FFFEFFF8FF2FF9FFE",
			168x"AF09FFBFF1FFCF6F7FFFDFFF8FFFEFFF8FF2FF9FFE",
			168x"AF09FFBFF1FFCF6F7FFFDFFF8FFFEFFF8FF2FF9FFE",
			168x"AF09FFBFF1FFCF6F7FFFDFFF8FFFEFFF8FF2FF9FFE",
			168x"AF09FFBFF1FFCF6F7FFFDFFF8FFFEFFF8FF2FF9FFE",
			168x"AF09FFBFF1FFCF6F7FFFDFFF8FFFEFFF8FF2FF9FFE",
			168x"AF09FFBFF1FFCF6F7FFFDFFF8FFFEFFF8FF2FF9FFE",
			168x"AF09FFBFF1FFCF6F7FFFDFFF8FFFEFFF8FF2FF9FFE",
			168x"AF09FFBFF1FFCF6F7FFFDFFF8FFFEFFF8FF2FF9FFE",
			168x"AF09FFBFF1FFCF6F7FFFDFFF8FFFEFFF8FF2FF9FFE",
			168x"AF09FFBFF1FFCF6F7FFFDFFF8FFFEFFF8FF2FF9FFE",
			168x"AF09FFBFF1FFCF6F7FFFDFFF8FFFEFFF8FF2FF9FFE",
			168x"AF09FFBFF1FFCF6F7FFFDFFF8FFFEFFF8FF2FF9FFE",
			168x"AF09FFBFF1FFCF6F7FFFDFFF8FFFEFFF8FF2FF9FFE",
			168x"AF09FFBFF1FFCF6F7FFFDFFF8FFFEFFF8FF2FF9FFE",
			168x"AF09FFBFF1FFCF6F7FFFDFFF8FFFEFFF8FF2FF9FFE",
			168x"AF09FFBFF1FFCF6F7FFFDFFF8FFFEFFF8FF2FF9FFE",
			168x"AF09FFBFF1FFCF6F7FFFDFFF8FFFEFFF8FF2FF9FFE",
			168x"AF09FFBFF1FFCF6F7FFFDFFF8FFFEFFF8FF2FF9FFE"
			);
	begin
		if (rising_edge(clk)) then
			if (ram_en = '1') then
				if (to_integer(unsigned(ram_addr)) < memory'length) then
					ram_dout <= memory(to_integer(unsigned(ram_addr)));
				else
					ram_dout <= (others => '1');
				end if;
			end if;
		end if;
	end process;

	buffer_ram_interfacer_inst: entity work.buffer_ram_interfacer
	generic map (
	  BUFFER_WORD_LEN => BUFFER_WORD_LEN,
	  RAM_DEPTH       => RAM_DEPTH      ,
	  RAM_WORD_LEN    => RAM_WORD_LEN   ,
	  ROWS => 1080, COLS => 1920,
	  BITS_PER_VAL    => BITS_PER_VAL
	)
	port map (
	  clk        => clk,
	  ram_addr   => ram_addr,
	  ram_en     => ram_en,
	  ram_dout   => ram_dout,
	  dout       => dout,
	  target_row => target_row,
	  target_col => target_col
	);



	test_process : process
	begin
		wait until rising_edge(CLK);
		wait for 100 ps;
		target_col <= 5; --entry 5
		target_row <= 5; --0 to 5 168x"AF09FFBFF1FFCF6F7FFFDFFF8FFFEFFF8FF2FF9FFE",
		wait for CLK_PERIOD * 4;

		target_col <= 7; --entry 7
		target_row <= 9; --4,5,0,1,2,3
		wait for CLK_PERIOD * 4;

		target_col <= 1; --entry 1
		target_row <= 0; --0 to 5
		wait for CLK_PERIOD * 4;

		target_col <= 1; --entry 1
		target_row <= 25; --6,0,1,2,3,4
		wait for CLK_PERIOD * 4;

		finish;
	end process;
	
end Behavioral;