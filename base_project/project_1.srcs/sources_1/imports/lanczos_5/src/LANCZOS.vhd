----------------------------------------------------------------------------------
-- Company: 
-- Engineer: 
-- 
-- Create Date: 12/05/2026 01:02:14 PM
-- Design Name: 
-- Module Name: LANCZOS - Behavioral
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
--library UNISIM;
--use UNISIM.VComponents.all;

entity LANCZOS is
    port(
        clk_read, clk_write : in std_logic;
		rst_read, rst_write : in std_logic;
        incoming_pixel : in std_logic_vector(23 downto 0);
        vid_pVDE_in_read, vid_pVDE_in_write, vid_pVSync_in_read, vid_pVSync_in_write : in std_logic;
        vid_pVDE_out : out std_logic;
		vid_pHSync_out, vid_pVSync_out : out std_logic;
        outgoing_pixel : out std_logic_vector(23 downto 0)
    );
end LANCZOS;

architecture Behavioral of LANCZOS is
begin
    pixel_upscale : entity work.frame_row_buffer
    port map(
        clk_read => clk_read,
        clk_write => clk_write,
        rst_read => rst_read,
        rst_write => rst_write,
        incoming_pixel => incoming_pixel,
        vid_pVDE_in_read => vid_pVDE_in_read,
        vid_pVDE_in_write => vid_pVDE_in_write,
        vid_pVSync_in_read => vid_pVSync_in_read,
        vid_pVSync_in_write => vid_pVSync_in_write,
        vid_pVDE_out => vid_pVDE_out,
        vid_pHSync_out => vid_pHSync_out,
        vid_pVSync_out => vid_pVSync_out,
        outgoing_pixel => outgoing_pixel
    );
end Behavioral;
