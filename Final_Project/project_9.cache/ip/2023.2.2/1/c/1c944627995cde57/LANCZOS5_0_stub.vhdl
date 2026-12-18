-- Copyright 1986-2022 Xilinx, Inc. All Rights Reserved.
-- Copyright 2022-2024 Advanced Micro Devices, Inc. All Rights Reserved.
-- --------------------------------------------------------------------------------
-- Tool Version: Vivado v.2023.2.2 (win64) Build 4126759 Thu Feb  8 23:53:51 MST 2024
-- Date        : Sat Dec  5 15:55:16 2026
-- Host        : Shanti_Desktop running 64-bit major release  (build 9200)
-- Command     : write_vhdl -force -mode synth_stub -rename_top decalper_eb_ot_sdeen_pot_pi_dehcac_xnilix -prefix
--               decalper_eb_ot_sdeen_pot_pi_dehcac_xnilix_ LANCZOS5_0_stub.vhdl
-- Design      : LANCZOS5_0
-- Purpose     : Stub declaration of top-level module interface
-- Device      : xc7z020clg400-1
-- --------------------------------------------------------------------------------
library IEEE;
use IEEE.STD_LOGIC_1164.ALL;

entity decalper_eb_ot_sdeen_pot_pi_dehcac_xnilix is
  Port ( 
    clk_read : in STD_LOGIC;
    clk_write : in STD_LOGIC;
    rst_read : in STD_LOGIC;
    rst_write : in STD_LOGIC;
    incoming_pixel : in STD_LOGIC_VECTOR ( 23 downto 0 );
    vid_pVDE_in_read : in STD_LOGIC;
    vid_pVDE_in_write : in STD_LOGIC;
    vid_pVSync_in_read : in STD_LOGIC;
    vid_pVSync_in_write : in STD_LOGIC;
    vid_pVDE_out : out STD_LOGIC;
    vid_pHSync_out : out STD_LOGIC;
    vid_pVSync_out : out STD_LOGIC;
    outgoing_pixel : out STD_LOGIC_VECTOR ( 23 downto 0 )
  );

end decalper_eb_ot_sdeen_pot_pi_dehcac_xnilix;

architecture stub of decalper_eb_ot_sdeen_pot_pi_dehcac_xnilix is
attribute syn_black_box : boolean;
attribute black_box_pad_pin : string;
attribute syn_black_box of stub : architecture is true;
attribute black_box_pad_pin of stub : architecture is "clk_read,clk_write,rst_read,rst_write,incoming_pixel[23:0],vid_pVDE_in_read,vid_pVDE_in_write,vid_pVSync_in_read,vid_pVSync_in_write,vid_pVDE_out,vid_pHSync_out,vid_pVSync_out,outgoing_pixel[23:0]";
attribute x_core_info : string;
attribute x_core_info of stub : architecture is "LANCZOS,Vivado 2023.2.2";
begin
end;
