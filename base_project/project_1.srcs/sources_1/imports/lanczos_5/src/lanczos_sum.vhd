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

-- Uncomment the following library declaration if using
-- arithmetic functions with Signed or Unsigned values
use IEEE.NUMERIC_STD.ALL;
use work.pixel_data_type_copy.all;

-- Uncomment the following library declaration if instantiating
-- any Xilinx leaf cells in this code.
--library UNISIM;
--use UNISIM.VComponents.all;

entity lanczos_sum is
    generic (
		LANCZOS_DIAMETER : positive := 6;
		is_buffer_transposed : bit := '0'; --if '1', then index is cols, rows; otherwise, rows, cols
		is_row_dim_ring_shape : bit := '1' --if '0', rows are not modulated. row 0 is always first row
    );
    port(
		clk : in std_logic;
		frame_rows_en, frame_cols_en : in std_logic_vector(0 to LANCZOS_DIAMETER-1);
		frame_row_modulo_end : in integer range 0 to LANCZOS_DIAMETER-1; --frame buffer wraps around on rows to avoid shifting rows with thousand+ elements
		frame_col_modulo_end : in integer range 0 to LANCZOS_DIAMETER-1; --frame buffer wraps around on cols to avoid shifting when retrieving stored cols from bram
		out_row_index, out_col_index : in integer range 0 to 5;
		frame_rows : in display_pixels(0 to LANCZOS_DIAMETER-1)(0 to LANCZOS_DIAMETER-1);
        result_R, result_G, result_B : out std_logic_vector((8-1) downto 0)
    );
end lanczos_sum;

architecture Behavioral of lanczos_sum is
	constant RED   : integer := 0;
	constant GREEN : integer := 1;
	constant BLUE  : integer := 2;
	constant RGB_BITS : integer := 8;
	constant FIVE  : integer := 5;
	constant THREE : integer := 3;
	constant ONE   : integer := 1;
	constant LANCZOS_RADIUS : integer := LANCZOS_DIAMETER/2;
	constant LANCZOS_PIXELS_COUNT : integer := LANCZOS_DIAMETER ** 2;
	constant LANCZOS_PIXELS_CEIL_LOG2 : integer := ceil_log2(LANCZOS_PIXELS_COUNT);
	constant CLKS_PER_COMPLETION : integer := LANCZOS_PIXELS_CEIL_LOG2 + 5;
	constant SUMS_LEN : integer := (2 ** (LANCZOS_PIXELS_CEIL_LOG2 + 1));
	
	constant SUMS_TEMP_SIGNED_LENGTH : integer := (RGB_BITS + 1) + (MANTISSA_BITS + 1);
	signal sumsR, sumsG, sumsB : signed_array(0 to SUMS_LEN - 1)(SUMS_TEMP_SIGNED_LENGTH - 1 downto 0);
	signal buffer_signal : display_pixels(0 to LANCZOS_DIAMETER-1)(0 to LANCZOS_DIAMETER-1);
	signal sums_div : signed_array(0 to LANCZOS_PIXELS_COUNT - 1)(MANTISSA_BITS + 1 - 1 downto 0);
	signal sums_div_on_off, sums_div_on_off2 : std_logic_vector(LANCZOS_PIXELS_COUNT-1 downto 0);
	type diff_int_vector is array(natural range<>) of integer range -4 to 3;
	signal rgbR_temp0, rgbG_temp0, rgbB_temp0 : unsigned_array(0 to LANCZOS_PIXELS_COUNT - 1)(RGB_BITS - 1 downto 0);
	signal rgbR_temp1, rgbG_temp1, rgbB_temp1 : unsigned_array(0 to LANCZOS_PIXELS_COUNT - 1)(RGB_BITS - 1 downto 0);
	signal rgbR_temp2, rgbG_temp2, rgbB_temp2 : unsigned_array(0 to LANCZOS_PIXELS_COUNT - 1)(RGB_BITS - 1 downto 0);
	type uv_addr_comp is array (natural range<>) of integer range 0 to 323;
	signal u, v : uv_addr_comp(0 to LANCZOS_DIAMETER-1);
	signal addr : uv_addr_comp(0 to LANCZOS_PIXELS_COUNT-1);
    signal RED_MSBs, GREEN_MSBs, BLUE_MSBs : std_logic_vector(1 downto 0);
begin
    RED_MSBs <= (sumsR(SUMS_LEN - 2)(sumsR(SUMS_LEN - 2)'left) & sumsR(SUMS_LEN - 2)(sumsR(SUMS_LEN - 2)'left-1));
    GREEN_MSBs <= (sumsG(SUMS_LEN - 2)(sumsG(SUMS_LEN - 2)'left) & sumsG(SUMS_LEN - 2)(sumsG(SUMS_LEN - 2)'left-1));
    BLUE_MSBs <= (sumsB(SUMS_LEN - 2)(sumsB(SUMS_LEN - 2)'left) & sumsB(SUMS_LEN - 2)(sumsB(SUMS_LEN - 2)'left-1));
	
	gen : case is_buffer_transposed generate
		when '1' =>
			rows : for row in 0 to LANCZOS_DIAMETER-1 generate
				cols : for col in 0 to LANCZOS_DIAMETER-1 generate
					buffer_signal(row)(col) <= frame_rows(col)(row);
				end generate cols;
			end generate rows;
		when '0' => 
			buffer_signal <= frame_rows;
	end generate gen;

	lanczos : process(clk)
		constant u1_const : uv_addr_comp(0 to 2 * LANCZOS_DIAMETER -1) := (0, 6, 12, 18, 24, 30, 0, 6, 12, 18, 24, 30);
		constant u2_const : uv_addr_comp(0 to 2 * LANCZOS_DIAMETER -1) := (108, 114, 120, 126, 132, 138, 108, 114, 120, 126, 132, 138);
		constant u3_const : uv_addr_comp(0 to 2 * LANCZOS_DIAMETER -1) := (216, 222, 228, 234, 240, 246, 216, 222, 228, 234, 240, 246);

		constant v1_const : uv_addr_comp(0 to 2 * LANCZOS_DIAMETER -1) := (0, 1, 2, 3, 4, 5, 0, 1, 2, 3, 4, 5);
		constant v2_const : uv_addr_comp(0 to 2 * LANCZOS_DIAMETER -1) := (36, 37, 38, 39, 40, 41, 36, 37, 38, 39, 40, 41);
		constant v3_const : uv_addr_comp(0 to 2 * LANCZOS_DIAMETER -1) := (72, 73, 74, 75, 76, 77, 72, 73, 74, 75, 76, 77);
	begin
		if (rising_edge(clk)) then
			case is_row_dim_ring_shape is
				when '0' =>
					case out_row_index is
						when 1 =>
							for z in 0 to 5 loop
								u(z) <= u1_const(z);
							end loop;
						when 3 =>
							for z in 0 to 5 loop
								u(z) <= u2_const(z);
							end loop;
						when 5 =>
							for z in 0 to 5 loop
								u(z) <= u3_const(z);
							end loop;
						when others => null;
					end case;
				when '1' =>
					case out_row_index is
						when 1 =>
							for z in 5 to 10 loop
								u(z - 5) <= u1_const(z - frame_row_modulo_end);
							end loop;
						when 3 =>
							for z in 5 to 10 loop
								u(z - 5) <= u2_const(z - frame_row_modulo_end);
							end loop;
						when 5 =>
							for z in 5 to 10 loop
								u(z - 5) <= u3_const(z - frame_row_modulo_end);
							end loop;
						when others => null;
					end case;
			end case;
			
			case out_col_index is
				when 1 =>
					for z in 5 to 10 loop
						v(z - 5) <= v1_const(z - frame_col_modulo_end);
					end loop;
				when 3 =>
					for z in 5 to 10 loop
						v(z - 5) <= v2_const(z - frame_col_modulo_end);
					end loop;
				when 5 =>
					for z in 5 to 10 loop
						v(z - 5) <= v3_const(z - frame_col_modulo_end);
					end loop;
				when others => null;
			end case;
			
			base_vals_rows : for row in 0 to LANCZOS_DIAMETER-1 loop --  5, 3, 1, 5, 3, 1, ..., 5, 3, 1
				base_vals_cols : for col in 0 to LANCZOS_DIAMETER-1 loop --  5, 3, 1, 5, 3, 1, ..., 5, 3, 1
					curr_index : for index in (row * LANCZOS_DIAMETER) + col to (row * LANCZOS_DIAMETER) + col loop
						addr(index) <= u(row) + v(col);
						
						sums_div_on_off(index) <= '1' when (frame_rows_en(row) and frame_cols_en(col)) = '1' else '0';
						sums_div_on_off2(index) <= sums_div_on_off(index);
						case sums_div_on_off2(index) is
							when '0' =>
								sums_div(index) <= (others => '0');
							when '1' =>
								sums_div(index) <= LANCZOS3_LUT(addr(index));
							when others => null;
						end case;

						--RED
						rgbR_temp0(index) <= unsigned(buffer_signal(row)(col)(RED));
						rgbR_temp1(index) <= rgbR_temp0(index);
						rgbR_temp2(index) <= rgbR_temp1(index);
						sumsR(index) <= signed('0' & rgbR_temp2(index)) * sums_div(index);

						--GREEN
						rgbG_temp0(index) <= unsigned(buffer_signal(row)(col)(GREEN));
						rgbG_temp1(index) <= rgbG_temp0(index);
						rgbG_temp2(index) <= rgbG_temp1(index);
						sumsG(index) <= signed('0' & rgbG_temp2(index)) * sums_div(index);

						--BLUE
						rgbB_temp0(index) <= unsigned(buffer_signal(row)(col)(BLUE));
						rgbB_temp1(index) <= rgbB_temp0(index);
						rgbB_temp2(index) <= rgbB_temp1(index);
						sumsB(index) <= signed('0' & rgbB_temp2(index)) * sums_div(index);
					end loop curr_index;
				end loop base_vals_cols;
			end loop base_vals_rows;
			if LANCZOS_PIXELS_COUNT < (SUMS_LEN/2) then
				sumsR(LANCZOS_PIXELS_COUNT to (SUMS_LEN/2)-1) <= (others => (others => '0'));
				sumsG(LANCZOS_PIXELS_COUNT to (SUMS_LEN/2)-1) <= (others => (others => '0'));
				sumsB(LANCZOS_PIXELS_COUNT to (SUMS_LEN/2)-1) <= (others => (others => '0'));
			end if;
			
			case RED_MSBs is
				when "00" =>
					result_R <= std_logic_vector(sumsR(SUMS_LEN - 2)(MANTISSA_BITS + (8-1) downto MANTISSA_BITS));
				when "01" =>
					result_R <= (others => '1');
				when "10" | "11" =>
					result_R <= (others => '0');
				when others => null;
			end case;

			case GREEN_MSBs is
				when "00" =>
					result_G <= std_logic_vector(sumsG(SUMS_LEN - 2)(MANTISSA_BITS + (8-1) downto MANTISSA_BITS));
				when "01" =>
					result_G <= (others => '1');
				when "10" | "11" =>
					result_G <= (others => '0');
				when others => null;
			end case;

			case BLUE_MSBs is
				when "00" =>
					result_B <= std_logic_vector(sumsB(SUMS_LEN - 2)(MANTISSA_BITS + (8-1) downto MANTISSA_BITS));
				when "01" =>
					result_B <= (others => '1');
				when "10" | "11" =>
					result_B <= (others => '0');
				when others => null;
			end case;

			LOG_ADD_iterations : for iterations in 1 to LANCZOS_PIXELS_CEIL_LOG2 loop
				LOG_ADD_steps : for step in 0 to -1 + integer_bit_shift_right(SUMS_LEN, iterations + 1) loop
					--start = sum i = [0, iterations - 1] (2 ** (LANCZOS_PIXELS_CEIL_LOG2 - i)) 
					--				= [0, LANCZOS_PIXELS_CEIL_LOG2] (2 ** i) - [0, LANCZOS_PIXELS_CEIL_LOG2 - iterations] (2 ** i)
					--              = 2 ** (LANCZOS_PIXELS_CEIL_LOG2 + 1 - iterations)(2 ** (iterations) - 1)
					-- 	--- 2 ** (LANCZOS_PIXELS_CEIL_LOG2 + 1 - iterations) = SUMS_LEN / (2 ** iterations)
					--				= (SUMS_LEN / (2 ** iterations)) * (2 ** (iterations) - 1)

					--prev_start    = start - (2 ** (LANCZOS_PIXELS_CEIL_LOG2 + 1 - iterations))
					--				= start - (SUMS_LEN / (2 ** iterations))
					--				= (SUMS_LEN / (2 ** iterations)) * (2 ** (iterations) - 2)
					--parent left  = prev_start + (step) * 2
					--parent right = prev_start + (step) * 2 + 1
					--curr 		  = start + step

					child : for index_child in (integer_bit_shift_right(SUMS_LEN, iterations) * ((2 ** iterations) - 1)) + step to (integer_bit_shift_right(SUMS_LEN, iterations) * ((2 ** iterations) - 1)) + step loop
						parents : for index_parent_left in (integer_bit_shift_right(SUMS_LEN, iterations) * ((2 ** iterations) - 2)) + (2 * step) to (integer_bit_shift_right(SUMS_LEN, iterations) * ((2 ** iterations) - 2)) + (2 * step) loop
							--RED
							sumsR(index_child) <= sumsR(index_parent_left) + sumsR(index_parent_left + 1);
							
							--GREEN
							sumsG(index_child) <= sumsG(index_parent_left) + sumsG(index_parent_left + 1);
							
							--BLUE
							sumsB(index_child) <= sumsB(index_parent_left) + sumsB(index_parent_left + 1);
						end loop parents;
					end loop child;
				end loop LOG_ADD_steps;
			end loop LOG_ADD_iterations;
		end if;
	end process;
	
	
	--i = [-a,a-1] --1915, 1075
	--j = [-a,a-1]


end Behavioral;