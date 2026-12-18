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

-- Uncomment the following library declaration if using
-- arithmetic functions with Signed or Unsigned values
use IEEE.NUMERIC_STD.ALL;

-- Uncomment the following library declaration if instantiating
-- any Xilinx leaf cells in this code.
--library UNISIM;
--use UNISIM.VComponents.all;

entity frame_row_buffer is
	generic (
		sync_polarity : std_logic := '1' --0 - negative = 1 0 1, 1 - positive 0 1 0
	);
    port(
        clk_read, clk_write : in std_logic;
		rst_read, rst_write : in std_logic;
        incoming_pixel : in std_logic_vector(23 downto 0);
        vid_pVDE_in_read, vid_pVDE_in_write, vid_pVSync_in_read, vid_pVSync_in_write : in std_logic;
        vid_pVDE_out : out std_logic := '0';
		vid_pHSync_out, vid_pVSync_out : out std_logic := not sync_polarity;
        outgoing_pixel : out std_logic_vector(23 downto 0) := (others => '0')
    );
end frame_row_buffer;

architecture Behavioral of frame_row_buffer is
	COMPONENT blk_mem_gen_0
	PORT (
		clka  :  IN STD_LOGIC;
		ena   :  IN STD_LOGIC;
		wea   :  IN STD_LOGIC_VECTOR(20 DOWNTO 0);
		addra :  IN STD_LOGIC_VECTOR(10 DOWNTO 0);
		dina  :  IN STD_LOGIC_VECTOR(167 DOWNTO 0);
		douta : OUT STD_LOGIC_VECTOR(167 DOWNTO 0);
		clkb  :  IN STD_LOGIC;
		enb   :  IN STD_LOGIC;
		web   :  IN STD_LOGIC_VECTOR(20 DOWNTO 0);
		addrb :  IN STD_LOGIC_VECTOR(10 DOWNTO 0);
		dinb  :  IN STD_LOGIC_VECTOR(167 DOWNTO 0);
		doutb : OUT STD_LOGIC_VECTOR(167 DOWNTO 0) 
	);
	END COMPONENT;
	constant CLK_1080_KHZ : integer := 148500;
	constant CLK_720_KHZ  : integer := 74250;
	constant LANCZOS_RADIUS : integer := 3;
	constant LANCZOS_DIAMETER : integer := 2 * LANCZOS_RADIUS;
    constant PIXELS_ROW_IN  : integer := 720;
    constant PIXELS_COL_IN  : integer := 1280;
    constant PIXELS_ROW_OUT : integer := 1080;
    constant PIXELS_COL_OUT : integer := 1920;
    signal lanczos_rows_buffer : display_pixels(0 to LANCZOS_DIAMETER-1)(0 to LANCZOS_DIAMETER-1);
    signal pixel_col_in : integer range 0 to PIXELS_COL_IN-1 := 0;
    signal pixel_row_in : integer range 0 to PIXELS_ROW_IN-1 := 0;

	constant RED   : integer := 0;
	constant GREEN : integer := 1;
	constant BLUE  : integer := 2;
	constant RGB_BITS : integer := 8;
	constant COLORS_PACKED_BIT_TOTAL : integer := (RGB_BITS * 3);
	signal buffer_ram_interfacer_dout : std_logic_vector(0 to LANCZOS_DIAMETER * COLORS_PACKED_BIT_TOTAL - 1);
	signal lanczos_buffer_col_transposed : display_pixels(0 to 0)(0 to LANCZOS_DIAMETER-1);

	-----block ram signals-----------
	signal bram_wr_start   : STD_LOGIC := '0';
	signal bram_wr_en      : STD_LOGIC_VECTOR(20 DOWNTO 0) := (20 downto 21 - COLORS_PACKED_BIT_TOTAL/8 => '1', others => '0');
	signal bram_din        : STD_LOGIC_VECTOR(167 DOWNTO 0) := (others => '0');

	constant BRAM_MAX_ADDR : integer := 1279;
	constant bram_wr_en_port2_ZERO : bram_wr_en'subtype := (others => '0');
	constant bram_din_port2_ZERO   : bram_din'subtype   := (others => '0');
	signal bram_read_en    : STD_LOGIC := '0';
	signal bram_read_addr  : std_logic_vector(10 DOWNTO 0) := (others => '0');
	signal bram_dout       : STD_LOGIC_VECTOR(167 DOWNTO 0);
	--------------------------------
	
	---------lanczos process / lanczos_sum component signals----------------------
	signal result_R, result_G, result_B : std_logic_vector(RGB_BITS-1 downto 0);

	constant ROW_IN_WINDOW_MIN  : integer := 2;
	constant COL_IN_WINDOW_MIN  : integer := 0;
	signal buffer_reader_curr_target_row  	: integer range 0 to PIXELS_ROW_IN -1 := 0;
	signal buffer_reader_curr_target_col  	: integer range 0 to PIXELS_COL_IN -1 := 0;
    signal lanczos_curr_frame_row_modulo_end  : integer range 0 to LANCZOS_DIAMETER -1 := ROW_IN_WINDOW_MIN; --frame buffer wraps around on rows to avoid shifting rows with thousand+ elements
    signal lanczos_curr_frame_col_modulo_end  : integer range 0 to LANCZOS_DIAMETER -1 := COL_IN_WINDOW_MIN; --frame buffer wraps around on cols to avoid shifting when retrieving stored cols from bram
	signal lanczos_frame_rows_en : std_logic_vector(0 to LANCZOS_DIAMETER-1) := (0 to ROW_IN_WINDOW_MIN => '1', others => '0');
	signal lanczos_frame_cols_en : std_logic_vector(0 to LANCZOS_DIAMETER-1) := (others => '0');
	constant FIVE  : integer := 5;
	constant THREE : integer := 3; 
	constant ONE   : integer := 1;
	signal lanczos_curr_col_neighbors_state  : integer range 0 to 5 := FIVE;
	signal lanczos_curr_row_neighbors_state  : integer range 0 to 5 := FIVE;

	constant LANCZOS_NEXT_PIXEL_COL_OUT_ST : integer := -3;  --neighbors of col_out -3 = [target_col_var = [ 0, 0]]
	constant LANCZOS_COL_BLANKING_COUNT_TOP : integer := 280 - 1 + LANCZOS_NEXT_PIXEL_COL_OUT_ST;
	signal lanczos_col_blanking_count : integer range 0 to LANCZOS_COL_BLANKING_COUNT_TOP := LANCZOS_COL_BLANKING_COUNT_TOP;
	constant LANCZOS_ROW_BLANKING_COUNT_TOP : integer := 45 * (PIXELS_COL_OUT + 280) - 1;
	signal lanczos_row_blanking_count : integer range 0 to LANCZOS_ROW_BLANKING_COUNT_TOP := LANCZOS_ROW_BLANKING_COUNT_TOP;
	
	signal lanczos_is_col_blanking : std_logic := '0';
	signal lanczos_is_row_blanking : std_logic := '0';

	signal lanczos_next_pixel_col_out : integer range LANCZOS_next_pixel_col_out_ST to PIXELS_COL_OUT-1 := LANCZOS_next_pixel_col_out_ST;
	signal lanczos_next_pixel_row_out : integer range 0 to PIXELS_ROW_OUT-1 := 0;

	signal lanczos_next_frame_col_modulo_end : integer range 0 to LANCZOS_DIAMETER-1 := COL_IN_WINDOW_MIN;
	signal lanczos_next_frame_row_modulo_end : integer range 0 to LANCZOS_DIAMETER-1 := ROW_IN_WINDOW_MIN;
	
	signal lanczos_target_col : integer range 0 to PIXELS_COL_IN-1 := COL_IN_WINDOW_MIN;
	signal lanczos_target_row : integer range 0 to PIXELS_ROW_IN-1 := ROW_IN_WINDOW_MIN;

	signal lanczos_next_col_neighbors_state : integer range 0 to FIVE := FIVE;
	signal lanczos_next_row_neighbors_state : integer range 0 to FIVE := FIVE;
	--row blanking = 45 rows
	--col blanking = 280 cols
	---------------------------------------------------------------------------------

	-----------------DELAY SIGNALS-------------------------
	signal counts_state : bit_vector(2 downto 0) := "000"; --lanczos, pixel_read, count
	constant LANCZOS_MIN_LATENCY : natural := (((9445 * clk_1080_KHZ - 1)/(2 * clk_720_KHZ)) + 1) - 1; --lanczos min latency from source 720p pixel stream to generate new pixels at hdmi 1080p speed. (74.25 -> 148.5) MHz
	constant PIXEL_READ_PIPELINE_COUNT_TOP : integer := 5-1;
	constant LANCZOS_PIPELINE_COUNT_TOP : integer := (11 + (ROW_IN_WINDOW_MIN + 1)) - 1;
	type rst_fsm is (wait_for_vertical_sync, wait_for_vDE_in, unwind);
	signal rst_state : rst_fsm := wait_for_vertical_sync;
	signal count : integer range 0 to LANCZOS_MIN_LATENCY := LANCZOS_MIN_LATENCY;
	signal pixel_read_pipeline_count : integer range 0 to PIXEL_READ_PIPELINE_COUNT_TOP := PIXEL_READ_PIPELINE_COUNT_TOP;
	signal lanczos_pipeline_count : integer range 0 to LANCZOS_PIPELINE_COUNT_TOP := LANCZOS_PIPELINE_COUNT_TOP;
	signal pixel_out_read_start, lanczos_start, pixel_out_start : std_logic := '0';
	------------------------------------------------------

	----------------PIXEL OUT SIGNALS---------------------
	signal pixel_out_next_pixel_col_out : integer range 0 to PIXELS_COL_OUT-1 := 0;
	signal pixel_out_next_pixel_row_out : integer range 0 to PIXELS_ROW_OUT-1 := 0;
	signal pixel_out_is_col_blanking : std_logic := '0';
	signal pixel_out_is_row_blanking : std_logic := '0';
	constant PIXEL_OUT_COL_BLANKING_COUNT_TOP : integer := 280-1;
	signal pixel_out_col_blanking_count : integer range 0 to PIXEL_OUT_COL_BLANKING_COUNT_TOP := 0;
	
	constant PIXEL_OUT_ROW_BLANKING_COUNT_TOP : integer := 45-1;
	signal pixel_out_row_blanking_count : integer range 0 to PIXEL_OUT_ROW_BLANKING_COUNT_TOP := 0;
	signal pixel_out_row_blanking_horizontal_pixel : integer range 0 to (PIXELS_COL_OUT + PIXEL_OUT_COL_BLANKING_COUNT_TOP) := 0;
	--row blanking = 45 rows
	--col blanking = 280 cols
	constant PIXEL_OUT_ROW_FRONT_PORCH   : integer := 4;
	constant PIXEL_OUT_ROW_SYNC_INTERVAL : integer := 5;
	constant PIXEL_OUT_COL_FRONT_PORCH   : integer := 88;
	constant PIXEL_OUT_COL_SYNC_INTERVAL : integer := 44;

	signal outgoing_pixel_sig : pixel;
	-----------------------------------------------------


	------------------BUFFER READER SIGNALS------------------
	signal   buffer_reader_next_target_col : integer range 0 to PIXELS_COL_IN-1 := COL_IN_WINDOW_MIN;
	signal   buffer_reader_next_target_row : integer range 0 to PIXELS_ROW_IN-1 := ROW_IN_WINDOW_MIN;
	
	signal   buffer_reader_col_neighbors_state : integer range 0 to FIVE := FIVE;
	signal   buffer_reader_row_neighbors_state : integer range 0 to FIVE := FIVE;	
	
	constant BUFFER_READER_NEXT_PIXEL_COL_OUT_ST : integer := -3;  --neighbors of col_out -3 = [target_col_var = [ 0, 0]]
	signal   buffer_reader_next_pixel_col_out : integer range BUFFER_READER_NEXT_PIXEL_COL_OUT_ST to PIXELS_COL_OUT-1 := BUFFER_READER_NEXT_PIXEL_COL_OUT_ST;
	signal   buffer_reader_next_pixel_row_out : integer range 0 to PIXELS_ROW_OUT-1 := 0;
	
	signal   buffer_reader_is_col_blanking : std_logic := '0';
	signal   buffer_reader_is_row_blanking : std_logic := '0';

	constant BUFFER_READER_COL_BLANKING_COUNT_TOP : integer := 280 - 1 + BUFFER_READER_NEXT_PIXEL_COL_OUT_ST;
	signal   buffer_reader_col_blanking_count : integer range 0 to BUFFER_READER_COL_BLANKING_COUNT_TOP := 0;
	
	constant BUFFER_READER_ROW_BLANKING_COUNT_TOP : integer := 45 * (PIXELS_COL_OUT + 280) + BUFFER_READER_COL_BLANKING_COUNT_TOP;
	signal   buffer_reader_row_blanking_count : integer range 0 to BUFFER_READER_ROW_BLANKING_COUNT_TOP := 0;
	
	--row blanking = 45 rows
	--col blanking = 280 cols
	-------------------------------------------------------

	------------------PIXEL INSERT SIGNALS-----------------
	type rst_fsm_insert is (wait_for_vertical_sync, flow);
	signal pixel_insert_din_offset : integer range 0 to bram_din'left := bram_din'left;
	signal pixel_insert_is_max : bit_vector(1 downto 0) := "00"; --col, row
	signal pixel_insert_next_col_in : integer range 0 to PIXELS_COL_IN-1 := 0;
	signal pixel_insert_bram_wr_en_var : bram_wr_en'subtype := (bram_wr_en'left downto bram_wr_en'length - COLORS_PACKED_BIT_TOTAL/8 => '1', others => '0');
	signal pixel_insert_rst_state : rst_fsm_insert := wait_for_vertical_sync;
	-------------------------------------------------------

	------------------SIGNALS FOR SIM-----------------------
	signal PIXEL_INSERT_SIG_new_pixel : std_logic_vector(COLORS_PACKED_BIT_TOTAL - 1 downto 0);
	--------------------------------------------------------
	
	signal incoming_pixel_sig : pixel;
begin
	incoming_pixel_sig(  RED) <= incoming_pixel(23 downto 16);
	incoming_pixel_sig(GREEN) <= incoming_pixel(15 downto  8);
	incoming_pixel_sig( BLUE) <= incoming_pixel( 7 downto  0);
	
	outgoing_pixel(23 downto 16) <= outgoing_pixel_sig(  RED);
	outgoing_pixel(15 downto  8) <= outgoing_pixel_sig(GREEN);
	outgoing_pixel( 7 downto  0) <= outgoing_pixel_sig( BLUE);

	buffer_col_transposed_gen : for i in 0 to lanczos_buffer_col_transposed(0)'right generate
		lanczos_buffer_col_transposed(0)(i)(RED)   <= buffer_ram_interfacer_dout(i * COLORS_PACKED_BIT_TOTAL to (i * COLORS_PACKED_BIT_TOTAL) + RGB_BITS - 1);
		lanczos_buffer_col_transposed(0)(i)(GREEN) <= buffer_ram_interfacer_dout(i * COLORS_PACKED_BIT_TOTAL + RGB_BITS to (i * COLORS_PACKED_BIT_TOTAL) + 2 * RGB_BITS - 1);
		lanczos_buffer_col_transposed(0)(i)(BLUE)  <= buffer_ram_interfacer_dout(i * COLORS_PACKED_BIT_TOTAL + 2 * RGB_BITS to (i * COLORS_PACKED_BIT_TOTAL) + 3 * RGB_BITS - 1);
	end generate;

	block_ram : blk_mem_gen_0
	PORT MAP (
		--width 168-bit = 24-bit * (ROWS(=6) + 1)
		--depth = 1280 = input_frame_columns(=1280)
		
		--portA write first for pixel insertion
		clka  => clk_write,
		ena   => bram_wr_start,
		wea   => bram_wr_en,
		addra => std_logic_vector(to_unsigned(pixel_col_in, ceil_log2(PIXELS_COL_IN))),
		dina  => bram_din,
		douta => open, --port only for writes
		
		--portB read first for pixel extraction
		clkb  => clk_read,
		enb   => bram_read_en,
		web   => bram_wr_en_port2_ZERO, --port only for reads
		addrb => bram_read_addr,
		dinb  => bram_din_port2_ZERO, --port only for reads
		doutb => bram_dout
	);


	startup_delay : process(clk_read)
  	begin
		if rising_edge(clk_read) then
			if (rst_read = '1') then
				rst_state <= wait_for_vertical_sync;
				pixel_out_read_start <= '0';
				lanczos_start <= '0';
				pixel_out_start <= '0';
			else
				if (rst_state = wait_for_vertical_sync and vid_pVSync_in_read = sync_polarity) then
					rst_state <= wait_for_vDE_in;
					counts_state <= (others => '0');
					count <= LANCZOS_MIN_LATENCY;
					pixel_read_pipeline_count <= PIXEL_READ_PIPELINE_COUNT_TOP;
					lanczos_pipeline_count <= LANCZOS_PIPELINE_COUNT_TOP;
				elsif (rst_state = wait_for_vDE_in and vid_pVDE_in_read = '1') then
					rst_state <= unwind;
				end if;
				if ((rst_state = wait_for_vDE_in and vid_pVDE_in_read = '1') or rst_state = unwind) then
					case counts_state is
						when "000" =>
							counts_state(0) <= '1' when count = 1 else '0';
							count <= count - 1;
						when "001" =>
							counts_state(1) <= '1' when pixel_read_pipeline_count = 1 else '0';
							pixel_out_read_start <= '1';
							pixel_read_pipeline_count <= pixel_read_pipeline_count - 1;
						when "011" =>
							counts_state(2) <= '1' when lanczos_pipeline_count = 1 else '0';
							lanczos_start <= '1';
							lanczos_pipeline_count <= lanczos_pipeline_count - 1;
						when "111" =>
							pixel_out_start <= '1';
						when others => null;
					end case;
				end if;
			end if;
		end if;
  	end process;

	buffer_ram_interfacer_inst: entity work.buffer_ram_interfacer
	generic map (
	BUFFER_WORD_LEN => buffer_ram_interfacer_dout'length,
	RAM_DEPTH       => BRAM_MAX_ADDR + 1,
	RAM_WORD_LEN    => bram_dout'length,
	ROWS 			=> PIXELS_ROW_IN, 
	COLS 			=> PIXELS_COL_IN,
	BITS_PER_VAL    => COLORS_PACKED_BIT_TOTAL
	)
	port map (
	clk        => clk_read,
	ram_addr   => bram_read_addr,
	ram_en     => bram_read_en,
	ram_dout   => bram_dout,
	dout       => buffer_ram_interfacer_dout,
	target_row => buffer_reader_curr_target_row,
	target_col => buffer_reader_curr_target_col
	);

	lanczos_sum_inst: entity work.lanczos_sum
	generic map (
	  LANCZOS_DIAMETER => LANCZOS_DIAMETER,
	  is_buffer_transposed => '1',
	  is_row_dim_ring_shape => '0'
	)
	port map (
	  clk => clk_read,
	  frame_rows_en 	   => lanczos_frame_rows_en,
	  frame_row_modulo_end => lanczos_curr_frame_row_modulo_end,
	  frame_cols_en 	   => lanczos_frame_cols_en,
	  frame_col_modulo_end => lanczos_curr_frame_col_modulo_end,
	  out_row_index        => lanczos_curr_row_neighbors_state,
	  out_col_index        => lanczos_curr_col_neighbors_state,
	  frame_rows           => lanczos_rows_buffer,
	  result_R             => result_R,
	  result_G             => result_G,
	  result_B             => result_B
	);

	pixel_out : process(clk_read)
	begin
		if (rising_edge(clk_read)) then
			if (pixel_out_start = '1') then
				if (pixel_out_is_row_blanking = '1') then
					outgoing_pixel_sig(RED)   <= (others => '0');
					outgoing_pixel_sig(GREEN) <= (others => '0');
					outgoing_pixel_sig(BLUE)  <= (others => '0');
					vid_pVDE_out <= '0';
					if (pixel_out_row_blanking_count = PIXEL_OUT_ROW_FRONT_PORCH) then
						vid_pVSync_out <= sync_polarity;
					elsif (pixel_out_row_blanking_count = (PIXEL_OUT_ROW_FRONT_PORCH + PIXEL_OUT_ROW_SYNC_INTERVAL)) then
						vid_pVSync_out <= not sync_polarity;
					end if;
					if (pixel_out_row_blanking_horizontal_pixel /= (PIXELS_COL_OUT + PIXEL_OUT_COL_BLANKING_COUNT_TOP)) then				
						pixel_out_row_blanking_horizontal_pixel <= pixel_out_row_blanking_horizontal_pixel + 1;
						if (pixel_out_row_blanking_horizontal_pixel = PIXELS_COL_OUT + PIXEL_OUT_COL_FRONT_PORCH) then
							vid_pHSync_out <= sync_polarity;
						elsif (pixel_out_row_blanking_horizontal_pixel = PIXELS_COL_OUT + (PIXEL_OUT_COL_FRONT_PORCH + PIXEL_OUT_COL_SYNC_INTERVAL)) then
							vid_pHSync_out <= not sync_polarity;
						end if;
					else
						pixel_out_row_blanking_horizontal_pixel <= 0;
						if (pixel_out_row_blanking_count /= (PIXEL_OUT_ROW_BLANKING_COUNT_TOP)) then
							pixel_out_row_blanking_count <= pixel_out_row_blanking_count + 1;
						else
							pixel_out_row_blanking_count <= 0;
							pixel_out_is_row_blanking <= '0';
						end if;
					end if;
				elsif (pixel_out_is_col_blanking = '1') then
					outgoing_pixel_sig(RED)   <= (others => '0');
					outgoing_pixel_sig(GREEN) <= (others => '0');
					outgoing_pixel_sig(BLUE)  <= (others => '0');
					vid_pVDE_out <= '0';
					if (pixel_out_col_blanking_count /= (PIXEL_OUT_COL_BLANKING_COUNT_TOP)) then
						pixel_out_col_blanking_count <= pixel_out_col_blanking_count + 1;
						if (pixel_out_col_blanking_count = PIXEL_OUT_COL_FRONT_PORCH) then
							vid_pHSync_out <= sync_polarity;
						elsif (pixel_out_col_blanking_count = (PIXEL_OUT_COL_FRONT_PORCH + PIXEL_OUT_COL_SYNC_INTERVAL)) then
							vid_pHSync_out <= not sync_polarity;
						end if;
					else
						pixel_out_col_blanking_count <= 0;
						pixel_out_is_col_blanking <= '0';
						if (pixel_out_next_pixel_row_out = (PIXELS_ROW_OUT-1)) then
							pixel_out_next_pixel_row_out <= 0;
							pixel_out_is_row_blanking <= '1';
						else
							pixel_out_next_pixel_row_out <= pixel_out_next_pixel_row_out + 1;
						end if;
					end if;
				else
					--if buffer is ready, send pixels
					outgoing_pixel_sig(RED)   <= result_R;
					outgoing_pixel_sig(GREEN) <= result_G;
					outgoing_pixel_sig(BLUE)  <= result_B;
					vid_pVDE_out <= '1';
					----------------------------------
					if (pixel_out_next_pixel_col_out = (PIXELS_COL_OUT-1)) then
						pixel_out_next_pixel_col_out <= 0;
						pixel_out_is_col_blanking <= '1';
					else
						pixel_out_next_pixel_col_out <= pixel_out_next_pixel_col_out + 1;
					end if;
				end if;
			else
				vid_pVDE_out   <= '0';
				vid_pHSync_out <= not sync_polarity;
				vid_pVSync_out <= not sync_polarity;
        		outgoing_pixel_sig <= (others => (others => '0'));
				pixel_out_next_pixel_col_out <= 0;
				pixel_out_next_pixel_row_out <= 0;
				pixel_out_is_col_blanking <= '0';
				pixel_out_is_row_blanking <= '0';
				pixel_out_col_blanking_count <= 0;
				pixel_out_row_blanking_count <= 0;
				pixel_out_row_blanking_horizontal_pixel <= 0;
			end if;
		end if;
	end process;


	lanczos : process(clk_read)		
	begin
		if (rising_edge(clk_read)) then
			if (lanczos_start = '1') then
				lanczos_rows_buffer(lanczos_next_frame_col_modulo_end) <= lanczos_buffer_col_transposed(0);
				
				lanczos_frame_cols_en(lanczos_next_frame_col_modulo_end) <= '1' when lanczos_target_col < (PIXELS_COL_IN - 1) else '0';
				lanczos_curr_frame_col_modulo_end <= lanczos_next_frame_col_modulo_end;
				lanczos_curr_frame_row_modulo_end <= lanczos_next_frame_row_modulo_end;
				
				lanczos_curr_col_neighbors_state <= lanczos_next_col_neighbors_state;
				lanczos_curr_row_neighbors_state <= lanczos_next_row_neighbors_state;

				if (lanczos_is_row_blanking = '1') then
					if (lanczos_row_blanking_count /= 0) then
						lanczos_row_blanking_count <= lanczos_row_blanking_count -1;
					else
						lanczos_row_blanking_count <= LANCZOS_ROW_BLANKING_COUNT_TOP;
						lanczos_is_row_blanking <= '0';
						lanczos_is_col_blanking <= '0';
					end if;
				elsif (lanczos_is_col_blanking = '1') then
					if (lanczos_col_blanking_count /= 0) then
						lanczos_col_blanking_count <= lanczos_col_blanking_count - 1;
					else
						lanczos_col_blanking_count <= LANCZOS_COL_BLANKING_COUNT_TOP;
						lanczos_is_col_blanking <= '0';

						if (lanczos_next_pixel_row_out = (PIXELS_ROW_OUT-1)) then
							--row blanking starts next clock cycle
							lanczos_next_pixel_row_out <= 0;

							lanczos_target_row <= ROW_IN_WINDOW_MIN;
							lanczos_next_frame_row_modulo_end <= ROW_IN_WINDOW_MIN;

							lanczos_frame_rows_en <= (0 to ROW_IN_WINDOW_MIN => '1', others => '0');
						
							lanczos_next_row_neighbors_state <= FIVE;
							
							lanczos_is_row_blanking <= '1';
						else
							lanczos_next_pixel_row_out <= lanczos_next_pixel_row_out + 1;

							if (lanczos_next_row_neighbors_state = FIVE or lanczos_next_row_neighbors_state = THREE) then
								if (lanczos_next_frame_row_modulo_end = (lanczos_rows_buffer(0)'length-1)) then
									lanczos_frame_rows_en(0) <= '1' when (lanczos_target_row < (PIXELS_ROW_IN-1)) else '0';
									lanczos_next_frame_row_modulo_end <= 0;
								else
									lanczos_next_frame_row_modulo_end <= lanczos_next_frame_row_modulo_end + 1;
									lanczos_frame_rows_en(lanczos_next_frame_row_modulo_end + 1) <= '1' when (lanczos_target_row < (PIXELS_ROW_IN-1)) else '0';
								end if;
						
								lanczos_target_row <= lanczos_target_row + 1;
								lanczos_next_row_neighbors_state <= lanczos_next_row_neighbors_state - 2;
						
							elsif (lanczos_next_row_neighbors_state = ONE) then
								lanczos_next_row_neighbors_state <= FIVE;
							end if;
						end if;
					end if;
				elsif (lanczos_next_pixel_col_out = (PIXELS_COL_OUT-1)) then
					---column blanking starts next clock cycle
					lanczos_next_pixel_col_out <= LANCZOS_next_pixel_col_out_ST;
					lanczos_target_col <= 0;
					lanczos_next_frame_col_modulo_end <= 0;
					
					lanczos_frame_cols_en <= (others => '0');
					
					lanczos_next_col_neighbors_state <= FIVE;

					lanczos_is_col_blanking <= '1';
				else
					lanczos_next_pixel_col_out <= lanczos_next_pixel_col_out + 1;					
					if (lanczos_next_col_neighbors_state = FIVE or lanczos_next_col_neighbors_state = THREE) then
						if (lanczos_next_frame_col_modulo_end < (lanczos_rows_buffer'length-1)) then
							lanczos_next_frame_col_modulo_end <= lanczos_next_frame_col_modulo_end + 1;
						else
							lanczos_next_frame_col_modulo_end <= 0;
						end if;
						lanczos_target_col <= lanczos_target_col + 1;
						lanczos_next_col_neighbors_state <= lanczos_next_col_neighbors_state - 2;
					
					elsif (lanczos_next_col_neighbors_state = ONE) then
						lanczos_next_col_neighbors_state <= FIVE;
					end if;
				end if;
			else
				lanczos_next_pixel_col_out <= LANCZOS_NEXT_PIXEL_COL_OUT_ST;
				lanczos_next_pixel_row_out <= 0;
				lanczos_next_frame_col_modulo_end <= COL_IN_WINDOW_MIN;
				lanczos_next_frame_row_modulo_end <= ROW_IN_WINDOW_MIN;
				lanczos_is_col_blanking <= '0';
				lanczos_is_row_blanking <= '0';
				lanczos_col_blanking_count <= LANCZOS_COL_BLANKING_COUNT_TOP;
				lanczos_row_blanking_count <= LANCZOS_ROW_BLANKING_COUNT_TOP;
				lanczos_target_col <= COL_IN_WINDOW_MIN;
				lanczos_target_row <= ROW_IN_WINDOW_MIN;
				lanczos_next_col_neighbors_state <= FIVE;
				lanczos_next_row_neighbors_state <= FIVE;
				lanczos_frame_cols_en <= (others => '0');
				lanczos_frame_rows_en <= (0 to ROW_IN_WINDOW_MIN => '1', others => '0');
			end if;
		end if;
	end process;


	pixel_out_buffer_reader : process(clk_read)
  	begin
		if (rising_edge(clk_read)) then
			if (pixel_out_read_start = '1') then
				if (buffer_reader_is_row_blanking) then
					--row blank here
					if (buffer_reader_row_blanking_count /= BUFFER_READER_ROW_BLANKING_COUNT_TOP) then
						buffer_reader_row_blanking_count <= buffer_reader_row_blanking_count + 1;
					else
						buffer_reader_row_blanking_count <= 0;
						buffer_reader_is_row_blanking <= '0';
						buffer_reader_is_col_blanking <= '0';
					end if;
				elsif (buffer_reader_is_col_blanking) then
					--col blank here
					if (buffer_reader_col_blanking_count /= BUFFER_READER_COL_BLANKING_COUNT_TOP) then
						buffer_reader_col_blanking_count <= buffer_reader_col_blanking_count + 1;
					else
						buffer_reader_col_blanking_count <= 0;
						buffer_reader_is_col_blanking <= '0';
					end if;
				else
					buffer_reader_curr_target_col <= buffer_reader_next_target_col;
					buffer_reader_curr_target_row <= buffer_reader_next_target_row;

					--advance pixel position
					if (buffer_reader_next_pixel_col_out = (PIXELS_COL_OUT-1)) then
						buffer_reader_next_pixel_col_out <= BUFFER_READER_NEXT_PIXEL_COL_OUT_ST;
						
						buffer_reader_next_target_col <= 0;
						
						buffer_reader_col_neighbors_state <= FIVE;

						buffer_reader_is_col_blanking <= '1';
						
						if (buffer_reader_next_pixel_row_out = (PIXELS_ROW_OUT-1)) then
							buffer_reader_next_pixel_row_out <= 0;

							buffer_reader_next_target_row <= ROW_IN_WINDOW_MIN;

							buffer_reader_row_neighbors_state <= FIVE;
							
							buffer_reader_is_row_blanking <= '1';
						else
							buffer_reader_next_pixel_row_out <= buffer_reader_next_pixel_row_out + 1;

							if (buffer_reader_row_neighbors_state = FIVE or buffer_reader_row_neighbors_state = THREE) then
								buffer_reader_next_target_row <= buffer_reader_next_target_row + 1;
								buffer_reader_row_neighbors_state <= buffer_reader_row_neighbors_state - 2;
							elsif (buffer_reader_row_neighbors_state = ONE) then
								buffer_reader_row_neighbors_state <= FIVE;
							end if;
						end if;
					else
						buffer_reader_next_pixel_col_out <= buffer_reader_next_pixel_col_out + 1;
					
						if (buffer_reader_col_neighbors_state = FIVE or buffer_reader_col_neighbors_state = THREE) then
							buffer_reader_next_target_col <= buffer_reader_next_target_col + 1;
							buffer_reader_col_neighbors_state <= buffer_reader_col_neighbors_state - 2;
						elsif (buffer_reader_col_neighbors_state = ONE) then
							buffer_reader_col_neighbors_state <= FIVE;
						end if;
					end if;
				end if;
			else
				buffer_reader_next_target_col <= COL_IN_WINDOW_MIN;
				buffer_reader_next_target_row <= ROW_IN_WINDOW_MIN;
				buffer_reader_col_neighbors_state <= FIVE;
				buffer_reader_row_neighbors_state <= FIVE;
				buffer_reader_next_pixel_col_out <= BUFFER_READER_NEXT_PIXEL_COL_OUT_ST;
				buffer_reader_next_pixel_row_out <= 0;
				buffer_reader_is_col_blanking <= '0';
				buffer_reader_is_row_blanking <= '0';
				buffer_reader_row_blanking_count <= 0;
				buffer_reader_col_blanking_count <= 0;
			end if;
		end if;
	end process;
	  
	pixel_insert : process(clk_write)
		variable new_pixel : std_logic_vector(COLORS_PACKED_BIT_TOTAL - 1 downto 0);
		constant COL_IS_MAX_INDEX : integer := 1;
		constant ROW_IS_MAX_INDEX : integer := 0;
-- 		your_instance_name : blk_mem_gen_0
-- 		PORT MAP (
--			--width 144-bit = 24-bit * ROWS(=6)
--			--depth = 1280 = input_frame_columns(=1280)
--			
--			--portA write first for pixel insertion
--			clka  => clk_write,
--  		ena   => bram_wr_start,
--			wea   => bram_wr_en,
--  	    addra => std_logic_vector(to_unsigned(pixel_col_in, ceil_log2(PIXELS_COL_IN))),
--			dina  => bram_din,
--			douta => open, --port only for writes
-- 		);
    begin
		if (rising_edge(clk_write)) then
			if (rst_write = '1') then
				pixel_insert_rst_state <= wait_for_vertical_sync;
			elsif (pixel_insert_rst_state = wait_for_vertical_sync and vid_pVSync_in_write = sync_polarity) then
				pixel_insert_din_offset <= bram_din'left;
				pixel_insert_bram_wr_en_var <= (bram_wr_en'left downto bram_wr_en'length - COLORS_PACKED_BIT_TOTAL/8 => '1', others => '0');
				pixel_insert_next_col_in <= 0;
				pixel_col_in <= 0;
				bram_wr_start <= '0';
				bram_din <= (others => '0');
    			pixel_row_in <= 0;
				pixel_insert_rst_state <= flow;
				pixel_insert_is_max <= (others => '0');
			elsif (pixel_insert_rst_state = flow) then
				if (vid_pVDE_in_write = '1') then
					bram_wr_start <= '1';
					new_pixel := (incoming_pixel_sig(RED), incoming_pixel_sig(GREEN), incoming_pixel_sig(BLUE));
					bram_din(pixel_insert_din_offset downto pixel_insert_din_offset + (1 - COLORS_PACKED_BIT_TOTAL)) <= new_pixel;
					pixel_col_in <= pixel_insert_next_col_in;
					bram_wr_en <= pixel_insert_bram_wr_en_var;

					case pixel_insert_is_max is --col, row
						when "00" | "01" =>
							pixel_insert_next_col_in <= pixel_insert_next_col_in + 1;
							pixel_insert_is_max(COL_IS_MAX_INDEX) <= '1' when pixel_insert_next_col_in = (PIXELS_COL_IN - 2) else '0';
						when "10" =>
							pixel_insert_next_col_in <= 0;
							pixel_insert_bram_wr_en_var <= (pixel_insert_bram_wr_en_var((COLORS_PACKED_BIT_TOTAL/8)-1 downto 0), pixel_insert_bram_wr_en_var(pixel_insert_bram_wr_en_var'left downto COLORS_PACKED_BIT_TOTAL/8));
							pixel_row_in <= pixel_row_in + 1;
							if (pixel_insert_din_offset < (2*COLORS_PACKED_BIT_TOTAL - 1)) then --right index becomes < 0
								pixel_insert_din_offset <= bram_din'left;
							else
								pixel_insert_din_offset <= pixel_insert_din_offset - COLORS_PACKED_BIT_TOTAL;
							end if;
							pixel_insert_is_max(COL_IS_MAX_INDEX) <= '0';
							pixel_insert_is_max(ROW_IS_MAX_INDEX) <= '1' when pixel_row_in = (PIXELS_ROW_IN - 2) else '0';
						when "11" =>
							pixel_insert_next_col_in <= 0;
							pixel_insert_bram_wr_en_var <= (bram_wr_en'left downto bram_wr_en'length - COLORS_PACKED_BIT_TOTAL/8 => '1', others => '0');
							pixel_row_in <= 0;
							pixel_insert_din_offset <= bram_din'left;
							pixel_insert_is_max <= (others => '0');
					end case;
				else
					bram_wr_start <= '0';
				end if;
			end if;
			PIXEL_INSERT_SIG_new_pixel <= new_pixel;
        end if;
    end process;

end Behavioral;