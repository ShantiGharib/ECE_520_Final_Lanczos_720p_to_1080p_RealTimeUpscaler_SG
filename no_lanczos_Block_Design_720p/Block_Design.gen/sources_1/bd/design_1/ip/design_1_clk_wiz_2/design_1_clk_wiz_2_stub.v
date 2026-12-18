// Copyright 1986-2022 Xilinx, Inc. All Rights Reserved.
// Copyright 2022-2024 Advanced Micro Devices, Inc. All Rights Reserved.
// --------------------------------------------------------------------------------
// Tool Version: Vivado v.2023.2.2 (win64) Build 4126759 Thu Feb  8 23:53:51 MST 2024
// Date        : Sun Nov  1 16:50:43 2026
// Host        : Shanti_Desktop running 64-bit major release  (build 9200)
// Command     : write_verilog -force -mode synth_stub
//               e:/Vivado/Projects/ECE_520_Final/Block_Design/Block_Design.gen/sources_1/bd/design_1/ip/design_1_clk_wiz_2/design_1_clk_wiz_2_stub.v
// Design      : design_1_clk_wiz_2
// Purpose     : Stub declaration of top-level module interface
// Device      : xc7z020clg400-1
// --------------------------------------------------------------------------------

// This empty module with port declaration file causes synthesis tools to infer a black box for IP.
// The synthesis directives are for Synopsys Synplify support to prevent IO buffer insertion.
// Please paste the declaration into a Verilog source file or add the file as an additional source.
module design_1_clk_wiz_2(clk_out1, reset, power_down, locked, clk_in1)
/* synthesis syn_black_box black_box_pad_pin="reset,power_down,locked,clk_in1" */
/* synthesis syn_force_seq_prim="clk_out1" */;
  output clk_out1 /* synthesis syn_isclock = 1 */;
  input reset;
  input power_down;
  output locked;
  input clk_in1;
endmodule
