----------------------------------------------------------------------------------
-- Company: 
-- Engineer: 
-- 
-- Create Date: 10/30/2026 09:39:06 PM
-- Design Name: 
-- Module Name: pixel_data_type_copy - Behavioral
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

-- Uncomment the following library declaration if instantiating
-- any Xilinx leaf cells in this code.
--library UNISIM;
--use UNISIM.VComponents.all;
package pixel_data_type_copy is
    type pixel is array(0 to 2) of std_logic_vector((8-1) downto 0);
    type display_pixels_col is array(natural range<>) of pixel;
	type display_pixels is array(natural range<>) of display_pixels_col;
	type slv_vector is array(natural range<>) of std_logic_vector;
	type int_vector is array(natural range<>) of integer;
	type unsigned_array is array(natural range<>) of unsigned;
	type signed_array is array(natural range<>) of signed;

    constant  INTEGER_BITS : integer :=  4;
    constant MANTISSA_BITS : integer := 12;
 
    function ceil_log2(number : positive) return integer;
	function integer_bit_shift_right(input : integer; bits_left : integer) return integer;
	function INTEGER_TO_STD_LOGIC_VECTOR(input : integer; N : integer) return std_logic_vector;
	function ABS_FUNC(input : integer) return integer;
	function ABS_MOD_FUNC(input : integer; modulo : integer) return integer;
	function MIN_VALUE(inputA : integer; inputB : integer) return integer;
	function MAX_VALUE(inputA : integer; inputB : integer) return integer;
	function STD_LOGIC_VECTOR_RESIZE(input : std_logic_vector; new_size : integer) return std_logic_vector;
  -- Lanczos3 2D weights, 12 fractional bits, each 36-tap phase sums to 4096
  -- addr = (phase_y*3 + phase_x)*36 + tap_y*6 + tap_x ; phase idx 0=1/6, 1=3/6, 2=5/6
  -- tap idx 0..5 = source pixel offset -2..+3 from X0=floor(sample pos); sample pos = X0 + frac
  type lanczos3_lut_t is array (0 to 323) of signed_array(ceil_log2(4096) + 1 - 1 downto 0);
  constant LANCZOS3_LUT : signed_array(0 to 323)(MANTISSA_BITS + 1 - 1 downto 0) := (
    13d"3", -13d"11", 13d"97", 13d"17", -13d"4", 13d"0", -13d"11", 13d"45", -13d"410", -13d"72", 13d"18", -13d"1",
    13d"97", -13d"410", 13d"3710", 13d"655", -13d"166", 13d"13", 13d"17", -13d"72", 13d"655", 13d"115", -13d"29", 13d"2",
    -13d"4", 13d"18", -13d"166", -13d"29", 13d"7", -13d"1", 13d"0", -13d"1", 13d"13", 13d"2", -13d"1", 13d"0",
    13d"2", -13d"14", 13d"62", 13d"62", -13d"14", 13d"2", -13d"11", 13d"58", -13d"263", -13d"263", 13d"58", -13d"11",
    13d"95", -13d"530", 13d"2387", 13d"2383", -13d"530", 13d"95", 13d"17", -13d"93", 13d"421", 13d"421", -13d"93", 13d"17",
    -13d"4", 13d"24", -13d"107", -13d"107", 13d"24", -13d"4", 13d"0", -13d"2", 13d"8", 13d"8", -13d"2", 13d"0",
    13d"0", -13d"4", 13d"17", 13d"97", -13d"11", 13d"3", -13d"1", 13d"18", -13d"72", -13d"410", 13d"45", -13d"11",
    13d"13", -13d"166", 13d"655", 13d"3710", -13d"410", 13d"97", 13d"2", -13d"29", 13d"115", 13d"655", -13d"72", 13d"17",
    -13d"1", 13d"7", -13d"29", -13d"166", 13d"18", -13d"4", 13d"0", -13d"1", 13d"2", 13d"13", -13d"1", 13d"0",
    13d"2", -13d"11", 13d"95", 13d"17", -13d"4", 13d"0", -13d"14", 13d"58", -13d"530", -13d"93", 13d"24", -13d"2",
    13d"62", -13d"263", 13d"2387", 13d"421", -13d"107", 13d"8", 13d"62", -13d"263", 13d"2383", 13d"421", -13d"107", 13d"8",
    -13d"14", 13d"58", -13d"530", -13d"93", 13d"24", -13d"2", 13d"2", -13d"11", 13d"95", 13d"17", -13d"4", 13d"0",
    13d"2", -13d"14", 13d"61", 13d"61", -13d"14", 13d"2", -13d"14", 13d"76", -13d"340", -13d"340", 13d"76", -13d"14",
    13d"61", -13d"340", 13d"1535", 13d"1531", -13d"340", 13d"61", 13d"61", -13d"340", 13d"1531", 13d"1531", -13d"340", 13d"61",
    -13d"14", 13d"76", -13d"340", -13d"340", 13d"76", -13d"14", 13d"2", -13d"14", 13d"61", 13d"61", -13d"14", 13d"2",
    13d"0", -13d"4", 13d"17", 13d"95", -13d"11", 13d"2", -13d"2", 13d"24", -13d"93", -13d"530", 13d"58", -13d"14",
    13d"8", -13d"107", 13d"421", 13d"2387", -13d"263", 13d"62", 13d"8", -13d"107", 13d"421", 13d"2383", -13d"263", 13d"62",
    -13d"2", 13d"24", -13d"93", -13d"530", 13d"58", -13d"14", 13d"0", -13d"4", 13d"17", 13d"95", -13d"11", 13d"2",
    13d"0", -13d"1", 13d"13", 13d"2", -13d"1", 13d"0", -13d"4", 13d"18", -13d"166", -13d"29", 13d"7", -13d"1",
    13d"17", -13d"72", 13d"655", 13d"115", -13d"29", 13d"2", 13d"97", -13d"410", 13d"3710", 13d"655", -13d"166", 13d"13",
    -13d"11", 13d"45", -13d"410", -13d"72", 13d"18", -13d"1", 13d"3", -13d"11", 13d"97", 13d"17", -13d"4", 13d"0",
    13d"0", -13d"2", 13d"8", 13d"8", -13d"2", 13d"0", -13d"4", 13d"24", -13d"107", -13d"107", 13d"24", -13d"4",
    13d"17", -13d"93", 13d"421", 13d"421", -13d"93", 13d"17", 13d"95", -13d"530", 13d"2387", 13d"2383", -13d"530", 13d"95",
    -13d"11", 13d"58", -13d"263", -13d"263", 13d"58", -13d"11", 13d"2", -13d"14", 13d"62", 13d"62", -13d"14", 13d"2",
    13d"0", -13d"1", 13d"2", 13d"13", -13d"1", 13d"0", -13d"1", 13d"7", -13d"29", -13d"166", 13d"18", -13d"4",
    13d"2", -13d"29", 13d"115", 13d"655", -13d"72", 13d"17", 13d"13", -13d"166", 13d"655", 13d"3710", -13d"410", 13d"97",
    -13d"1", 13d"18", -13d"72", -13d"410", 13d"45", -13d"11", 13d"0", -13d"4", 13d"17", 13d"97", -13d"11", 13d"3"
  );

end package;

package body pixel_data_type_copy is
	function STD_LOGIC_VECTOR_RESIZE(input : std_logic_vector; new_size : integer) return std_logic_vector is
		variable input_var : std_logic_vector(new_size -1 downto 0);
	begin
		if (new_size > input'length) then
			input_var(input'length -1 downto 0) := input;
			input_var(input_var'length - 1 downto input'length) := (others => '0');
			return input_var;
		else
			return input;
		end if;
	end function;

	function ABS_FUNC(input : integer) return integer is
	begin
		if (input < 0) then
			return -input;
		else
			return input;
		end if;
	end function;
	function ABS_MOD_FUNC(input : integer; modulo : integer) return integer is
  	begin
		--assumption is difference from 0 is always less than modulo. if not guaranteed, this isn't the correct choice of a function
		if (input < 0) then
			return input + modulo;
		else
			return input;
		end if;
  	end function;

	function MIN_VALUE(inputA : integer; inputB : integer) return integer is
	begin
		if (inputA < inputB) then
			return inputA;
		else
			return inputB;
		end if;
	end function;

	function MAX_VALUE(inputA : integer; inputB : integer) return integer is
	begin
		if (inputA > inputB) then
			return inputA;
		else
			return inputB;
		end if;
	end function;

	function integer_bit_shift_right(input : integer; bits_left : integer) return integer is
	begin
		--bits left MUST be LESS THAN OR EQUAL to 32
		return to_integer(to_unsigned(input, 32)(31 downto bits_left));
	end function;
	
    function ceil_log2(number : positive) return integer is
        variable num : integer := 1;
        variable ans : integer := 0;
    begin
        while (num < number) loop
            num := num * 2;
            ans := ans + 1;
        end loop;
        return ans;
    end function;

	function INTEGER_TO_STD_LOGIC_VECTOR(input : integer; N : integer) return std_logic_vector is
  	begin
		return std_logic_vector(to_unsigned(input, N));
  	end function;
    
end package body;