----------------------------------------------------------------------------------
-- Company: 
-- Engineer: 
-- 
-- Create Date: 12/03/2026 03:49:26 PM
-- Design Name: 
-- Module Name: top - Behavioral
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
--use IEEE.NUMERIC_STD.ALL;

-- Uncomment the following library declaration if instantiating
-- any Xilinx leaf cells in this code.
library UNISIM;
use UNISIM.VComponents.all;

entity top is
  Port (
	Rx_HPD : out std_logic;
	Tx_HPD : in std_logic;
	aPixelClkLckd_out : out std_logic;
	hdmi_in_clk_n : in std_logic;
	hdmi_in_clk_p : in std_logic;
	hdmi_in_data_n : in std_logic_vector(2 downto 0);
	hdmi_in_data_p : in std_logic_vector(2 downto 0);
	hdmi_in_ddc_scl_io : inout std_logic;
	hdmi_in_ddc_sda_io : inout std_logic;
	hdmi_out_clk_n : out std_logic;
	hdmi_out_clk_p : out std_logic;
	hdmi_out_data_n : out std_logic_vector(2 downto 0);
	hdmi_out_data_p : out std_logic_vector(2 downto 0);
	locked_out : out std_logic;
  	pLocked_out : out std_logic;
  	pRst_n : in std_logic;
  	pRst_n_out : out std_logic;
  	powered_off : in std_logic;
  	powered_off_out : out std_logic;
  	reset_rtl : in std_logic;
  	reset_rtl_out : out std_logic;
  	sys_clock : in std_logic
  );
end top;

architecture Behavioral of top is
component clk_wiz_0
port
 (-- Clock in ports 125MHz
  -- Clock out ports 200 MHz
  clk_out1          : out    std_logic;
  -- Status and control signals
  reset             : in     std_logic;
  power_down        : in     std_logic;
  locked            : out    std_logic;
  clk_in1           : in     std_logic
 );
end component;
component clk_wiz_1
port
 (-- Clock in ports 74.25 MHz
  -- Clock out ports 148.5 MHz
  clk_out1          : out    std_logic;
  -- Status and control signals
  reset             : in     std_logic;
  power_down        : in     std_logic;
  locked            : out    std_logic;
  clk_in1           : in     std_logic
 );
end component;
COMPONENT dvi2rgb_0
  PORT (
    TMDS_Clk_p : IN STD_LOGIC;
    TMDS_Clk_n : IN STD_LOGIC;
    TMDS_Data_p : IN STD_LOGIC_VECTOR(2 DOWNTO 0);
    TMDS_Data_n : IN STD_LOGIC_VECTOR(2 DOWNTO 0);
    RefClk : IN STD_LOGIC;
    aRst_n : IN STD_LOGIC;
    vid_pData : OUT STD_LOGIC_VECTOR(23 DOWNTO 0);
    vid_pVDE : OUT STD_LOGIC;
    vid_pHSync : OUT STD_LOGIC;
    vid_pVSync : OUT STD_LOGIC;
    PixelClk : OUT STD_LOGIC;
    aPixelClkLckd : OUT STD_LOGIC;
    pLocked : OUT STD_LOGIC;
    SDA_I : IN STD_LOGIC;
    SDA_O : OUT STD_LOGIC;
    SDA_T : OUT STD_LOGIC;
    SCL_I : IN STD_LOGIC;
    SCL_O : OUT STD_LOGIC;
    SCL_T : OUT STD_LOGIC;
    pRst_n : IN STD_LOGIC 
  );
END COMPONENT;
COMPONENT LANCZOS5_0
  PORT (
    clk_read : IN STD_LOGIC;
    clk_write : IN STD_LOGIC;
    rst_read : IN STD_LOGIC;
    rst_write : IN STD_LOGIC;
    incoming_pixel : IN STD_LOGIC_VECTOR(23 DOWNTO 0);
    vid_pVDE_in_read : IN STD_LOGIC;
    vid_pVDE_in_write : IN STD_LOGIC;
    vid_pVSync_in_read : IN STD_LOGIC;
    vid_pVSync_in_write : IN STD_LOGIC;
    vid_pVDE_out : OUT STD_LOGIC;
    vid_pHSync_out : OUT STD_LOGIC;
    vid_pVSync_out : OUT STD_LOGIC;
    outgoing_pixel : OUT STD_LOGIC_VECTOR(23 DOWNTO 0)
  );
END COMPONENT;
COMPONENT rgb2dvi_0
  PORT (
    TMDS_Clk_p : OUT STD_LOGIC;
    TMDS_Clk_n : OUT STD_LOGIC;
    TMDS_Data_p : OUT STD_LOGIC_VECTOR(2 DOWNTO 0);
    TMDS_Data_n : OUT STD_LOGIC_VECTOR(2 DOWNTO 0);
    aRst : IN STD_LOGIC;
    vid_pData : IN STD_LOGIC_VECTOR(23 DOWNTO 0);
    vid_pVDE : IN STD_LOGIC;
    vid_pHSync : IN STD_LOGIC;
    vid_pVSync : IN STD_LOGIC;
    PixelClk : IN STD_LOGIC 
  );
END COMPONENT;
signal clk_200MHz_Ref : std_logic;
signal clk_720  : std_logic;
signal clk_1080 : std_logic;
signal rgb, rgb_out : std_logic_vector(23 downto 0);
signal vid_pVDE_in_sig : std_logic;
signal locked_out1, locked_out2, pLocked_sig : std_logic; 
signal   vid_pVDE_out_sig : STD_LOGIC;
signal vid_pHSync_out_sig : STD_LOGIC;
signal vid_pVSync_out_sig : STD_LOGIC;
signal vid_pHSync_sig 	  : STD_LOGIC;
signal vid_pVSync_sig 	  : STD_LOGIC;
signal hdmi_in_ddc_sda_i, hdmi_in_ddc_sda_o, hdmi_in_ddc_sda_t : std_logic;
signal hdmi_in_ddc_scl_i, hdmi_in_ddc_scl_o, hdmi_in_ddc_scl_t : std_logic;
signal rst_write : std_logic := '1';
signal rst_read : std_logic_vector(1 downto 0) := (others => '1');
signal rgb2div_rst : std_logic := '1';
signal vid_pVSync_in_synced : std_logic_vector(1 downto 0) := (others => '1');
signal vid_pVDE_in_synced : std_logic_vector(1 downto 0) := (others => '0');
attribute ASYNC_REG : string;
attribute ASYNC_REG of rst_read             : signal is "TRUE";
attribute ASYNC_REG of rgb2div_rst          : signal is "TRUE";
attribute ASYNC_REG of vid_pVSync_in_synced : signal is "TRUE";
attribute ASYNC_REG of vid_pVDE_in_synced   : signal is "TRUE";
begin

	pVsync_process : process(clk_1080)
	begin
		if (rising_edge(clk_1080)) then
			vid_pVSync_in_synced(0) <= vid_pVSync_in_synced(1);
			vid_pVSync_in_synced(1) <= vid_pVSync_sig;

			vid_pVDE_in_synced(0) <= vid_pVDE_in_synced(1);
			vid_pVDE_in_synced(1) <= vid_pVDE_in_sig;
		end if;
	end process;

	pRst_n_out <= pRst_n;
	locked_out <= locked_out2;
	pLocked_out <= pLocked_sig;
	powered_off_out <= powered_off;
	reset_rtl_out <= reset_rtl;
	Rx_HPD <= Tx_HPD;
    
    
	clk_wiz_0_inst: clk_wiz_0
	port map (
	  clk_out1   => clk_200MHz_Ref,
	  reset      => reset_rtl,
	  power_down => powered_off,
	  locked     => locked_out1,
	  clk_in1    => sys_clock
	);
	
	clk_wiz_1_inst: clk_wiz_1
	port map (
	  clk_out1   => clk_1080,
	  reset      => reset_rtl,
	  power_down => powered_off,
	  locked     => locked_out2,
	  clk_in1    => clk_720
	);
	
	dvi2rgb_0_inst: dvi2rgb_0
	port map (
	  TMDS_Clk_p    => hdmi_in_clk_p,
	  TMDS_Clk_n    => hdmi_in_clk_n,
	  TMDS_Data_p   => hdmi_in_data_p,
	  TMDS_Data_n   => hdmi_in_data_n,
	  RefClk        => clk_200MHz_Ref,
	  aRst_n        => locked_out1,
	  vid_pData     => rgb,
	  vid_pVDE      => vid_pVDE_in_sig,
	  vid_pHSync    => vid_pHSync_sig,
	  vid_pVSync    => vid_pVSync_sig,
	  PixelClk      => clk_720,
	  aPixelClkLckd => aPixelClkLckd_out,
	  pLocked       => pLocked_sig,
	  SDA_I         => hdmi_in_ddc_sda_i,
	  SDA_O         => hdmi_in_ddc_sda_o,
	  SDA_T         => hdmi_in_ddc_sda_t,
	  SCL_I         => hdmi_in_ddc_scl_i,
	  SCL_O         => hdmi_in_ddc_scl_o,
	  SCL_T         => hdmi_in_ddc_scl_t,
	  pRst_n        => pRst_n
	);

    read_reset : process(clk_1080)
    begin
        if (rising_edge(clk_1080)) then
            rst_read(0) <= rst_read(1);
			rgb2div_rst <= rst_read(1);
            rst_read(1) <= not (pLocked_sig and locked_out2);
        end if;    
    end process;

    write_reset : process(clk_720)
    begin
        if (rising_edge(clk_720)) then
            rst_write <= not pLocked_sig;
        end if;   
    end process;
    
	frame_row_buffer_0_inst: LANCZOS5_0
	port map (
	  clk_read             => clk_1080,
	  clk_write            => clk_720,
	  rst_write            => rst_write,
	  rst_read             => rst_read(0),
	  incoming_pixel       => rgb,
	  vid_pVDE_in_read     => vid_pVDE_in_synced(0),
	  vid_pVDE_in_write    => vid_pVDE_in_sig,
	  vid_pVSync_in_read   => vid_pVSync_in_synced(0),
	  vid_pVSync_in_write  => vid_pVSync_sig,
	  vid_pVDE_out   	   =>   vid_pVDE_out_sig,
	  vid_pHSync_out 	   => vid_pHSync_out_sig,
	  vid_pVSync_out 	   => vid_pVSync_out_sig,
	  outgoing_pixel 	   => rgb_out
	);
	
	rgb2dvi_0_inst: rgb2dvi_0
	port map (
	  TMDS_Clk_p  => hdmi_out_clk_p,
	  TMDS_Clk_n  => hdmi_out_clk_n,
	  TMDS_Data_p => hdmi_out_data_p,
	  TMDS_Data_n => hdmi_out_data_n,
	  aRst        => rgb2div_rst,
	  vid_pData   => rgb_out,
	  vid_pVDE    =>   vid_pVDE_out_sig,
	  vid_pHSync  => vid_pHSync_out_sig,
	  vid_pVSync  => vid_pVSync_out_sig,
	  PixelClk    => clk_1080
	);
	IOBUF_inst : IOBUF
	port map (
	O => hdmi_in_ddc_sda_i,     -- Buffer output
	IO => hdmi_in_ddc_sda_io,   -- Buffer inout port (connect directly to top-level port)
	I => hdmi_in_ddc_sda_o,     -- Buffer input
	T => hdmi_in_ddc_sda_t      -- 3-state enable input, high=input, low=output
	);

	IOBUF_inst1 : IOBUF
	port map (
	O => hdmi_in_ddc_scl_i,     -- Buffer output
	IO => hdmi_in_ddc_scl_io,   -- Buffer inout port (connect directly to top-level port)
	I => hdmi_in_ddc_scl_o,     -- Buffer input
	T => hdmi_in_ddc_scl_t      -- 3-state enable input, high=input, low=output
	);

end Behavioral;