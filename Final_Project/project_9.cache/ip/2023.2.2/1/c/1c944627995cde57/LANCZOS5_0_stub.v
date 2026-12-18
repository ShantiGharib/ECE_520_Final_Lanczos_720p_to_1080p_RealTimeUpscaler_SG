// Copyright 1986-2022 Xilinx, Inc. All Rights Reserved.
// Copyright 2022-2024 Advanced Micro Devices, Inc. All Rights Reserved.
// --------------------------------------------------------------------------------
// Tool Version: Vivado v.2023.2.2 (win64) Build 4126759 Thu Feb  8 23:53:51 MST 2024
// Date        : Sat Dec  5 15:55:16 2026
// Host        : Shanti_Desktop running 64-bit major release  (build 9200)
// Command     : write_verilog -force -mode synth_stub -rename_top decalper_eb_ot_sdeen_pot_pi_dehcac_xnilix -prefix
//               decalper_eb_ot_sdeen_pot_pi_dehcac_xnilix_ LANCZOS5_0_stub.v
// Design      : LANCZOS5_0
// Purpose     : Stub declaration of top-level module interface
// Device      : xc7z020clg400-1
// --------------------------------------------------------------------------------

// This empty module with port declaration file causes synthesis tools to infer a black box for IP.
// The synthesis directives are for Synopsys Synplify support to prevent IO buffer insertion.
// Please paste the declaration into a Verilog source file or add the file as an additional source.
(* x_core_info = "LANCZOS,Vivado 2023.2.2" *)
module decalper_eb_ot_sdeen_pot_pi_dehcac_xnilix(clk_read, clk_write, rst_read, rst_write, 
  incoming_pixel, vid_pVDE_in_read, vid_pVDE_in_write, vid_pVSync_in_read, 
  vid_pVSync_in_write, vid_pVDE_out, vid_pHSync_out, vid_pVSync_out, outgoing_pixel)
/* synthesis syn_black_box black_box_pad_pin="rst_read,rst_write,incoming_pixel[23:0],vid_pVDE_in_read,vid_pVDE_in_write,vid_pVSync_in_read,vid_pVSync_in_write,vid_pVDE_out,vid_pHSync_out,vid_pVSync_out,outgoing_pixel[23:0]" */
/* synthesis syn_force_seq_prim="clk_read" */
/* synthesis syn_force_seq_prim="clk_write" */;
  input clk_read /* synthesis syn_isclock = 1 */;
  input clk_write /* synthesis syn_isclock = 1 */;
  input rst_read;
  input rst_write;
  input [23:0]incoming_pixel;
  input vid_pVDE_in_read;
  input vid_pVDE_in_write;
  input vid_pVSync_in_read;
  input vid_pVSync_in_write;
  output vid_pVDE_out;
  output vid_pHSync_out;
  output vid_pVSync_out;
  output [23:0]outgoing_pixel;
endmodule
