 ----------------------------------------------------------------------------------
 -- Company: 
 -- Engineer: 
 -- 
 -- Create Date: 10/27/2026 03:51:21 PM
 -- Design Name: 
 -- Module Name: buffer_ram_interfacer - Behavioral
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

-- Uncomment the following library declaration if using
-- arithmetic functions with Signed or Unsigned values
use IEEE.NUMERIC_STD.ALL;

-- Uncomment the following library declaration if instantiating
-- any Xilinx leaf cells in this code.
--library UNISIM;
--use UNISIM.VComponents.all;

entity buffer_ram_interfacer is
	generic (
		BUFFER_WORD_LEN : positive;
		RAM_DEPTH	    : positive;
		RAM_WORD_LEN    : positive;
		ROWS, COLS	    : natural;
		BITS_PER_VAL    : positive := 8
	);
    port(
		clk : in std_logic;
		ram_addr : out std_logic_vector(ceil_log2(RAM_DEPTH)-1 downto 0) := (others => '0');
		ram_en   : out std_logic;
		ram_dout : in  std_logic_vector(RAM_WORD_LEN-1 downto 0);
		dout     : out std_logic_vector(0 to BUFFER_WORD_LEN-1) := (others => '0');
		target_row : in integer range 0 to ROWS-1;
		target_col : in integer range 0 to COLS-1
    );
end buffer_ram_interfacer;

architecture Behavioral of buffer_ram_interfacer is
	constant BUFFER_VALUES_PER_WORD : integer := BUFFER_WORD_LEN / BITS_PER_VAL;
	constant RAM_VALUES_PER_WORD    : integer := RAM_WORD_LEN / BITS_PER_VAL;
	signal row_ram_st_index_shift_reg : integer range 0 to RAM_VALUES_PER_WORD-1;
	type ram_offset_vector is array(natural range<>) of row_ram_st_index_shift_reg'subtype;
	signal row_ram_offsets : ram_offset_vector(BUFFER_VALUES_PER_WORD-1 downto 0);
begin
	assert target_row >= 0 and target_col >= 0 and RAM_VALUES_PER_WORD >= BUFFER_VALUES_PER_WORD severity failure;

	ram_en <= '1';
	ram_access : process(clk)
  	begin
		if (rising_edge(clk)) then
			--pipeline
			--g1: buffer sends target_row, target_col
			--g2: read target_row, target_col, calc u, v and send u, v to ram -- u = row; v = col
			--g3: ram reads u,v and sends dout | compute offsets based on u_prev and v_prev
			--g4: send dout to buffer
			--g5: buffer can read dout


			------------g5-------------------
				---EMPTY-------
			---------------------------------

			------------g4-------------------
			for i in 0 to BUFFER_VALUES_PER_WORD - 1 loop
			     dout(i * BITS_PER_VAL to (i + 1) * BITS_PER_VAL - 1) <= ram_dout(ram_dout'left - row_ram_offsets(i) * BITS_PER_VAL downto (ram_dout'length - BITS_PER_VAL) - row_ram_offsets(i) * BITS_PER_VAL);
			end loop;

			---------------------------------

			------------g3-------------------
			for i in 0 to BUFFER_VALUES_PER_WORD - 1 loop
			    if row_ram_st_index_shift_reg > (RAM_VALUES_PER_WORD - 1 - i) then
			        row_ram_offsets(i) <= (row_ram_st_index_shift_reg + (i - RAM_VALUES_PER_WORD));
				else
					row_ram_offsets(i) <= (row_ram_st_index_shift_reg + i);
			    end if;
			end loop;
			---------------------------------

			------------g2-------------------
			--ram[][] --> ram[frame_col % RAM_DEPTH][frame_row % RAM_VALUES_PER_WORD]
			--target_col = frame_col
			--addr = frame_col % RAM_DEPTH
			ram_addr <= std_logic_vector(to_unsigned(target_col rem RAM_DEPTH, ram_addr'length));

			--row_end_index = target_row % RAM_VALUES_PER_WORD
			--row_st_index = (row_end_index - (BUFFER_VALUES_PER_WORD-1)) % RAM_VALUES_PER_WORD
			--dout = (ram[][row_st_index], ram[][(row_st_index + 1) rem ], ..., ram[][target_row rem RAM_VALUES_PER_WORD])
			if (target_row > (BUFFER_VALUES_PER_WORD - 2)) then
				row_ram_st_index_shift_reg <= (target_row - (BUFFER_VALUES_PER_WORD-1)) rem RAM_VALUES_PER_WORD;
			else
				row_ram_st_index_shift_reg <= 0;
			end if;
			---------------------------------

			-------------g1------------------
				---EMPTY------
			---------------------------------
		end if;
  	end process;

end Behavioral;
