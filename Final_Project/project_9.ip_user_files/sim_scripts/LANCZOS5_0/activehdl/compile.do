transcript off
onbreak {quit -force}
onerror {quit -force}
transcript on

vlib work
vlib activehdl/xpm
vlib activehdl/blk_mem_gen_v8_4_7
vlib activehdl/xil_defaultlib

vmap xpm activehdl/xpm
vmap blk_mem_gen_v8_4_7 activehdl/blk_mem_gen_v8_4_7
vmap xil_defaultlib activehdl/xil_defaultlib

vlog -work xpm  -sv2k12 -l xpm -l blk_mem_gen_v8_4_7 -l xil_defaultlib \
"E:/Vivado/Xilinx/Vivado/2023.2/data/ip/xpm/xpm_cdc/hdl/xpm_cdc.sv" \
"E:/Vivado/Xilinx/Vivado/2023.2/data/ip/xpm/xpm_memory/hdl/xpm_memory.sv" \

vcom -work xpm -93  \
"E:/Vivado/Xilinx/Vivado/2023.2/data/ip/xpm/xpm_VCOMP.vhd" \

vlog -work blk_mem_gen_v8_4_7  -v2k5 -l xpm -l blk_mem_gen_v8_4_7 -l xil_defaultlib \
"../../../ipstatic/simulation/blk_mem_gen_v8_4.v" \

vlog -work xil_defaultlib  -v2k5 -l xpm -l blk_mem_gen_v8_4_7 -l xil_defaultlib \
"../../../ip/LANCZOS5_0/src/blk_mem_gen_0/sim/blk_mem_gen_0.v" \

vcom -work xil_defaultlib -2008  \
"../../../ip/LANCZOS5_0/src/pixel_data_type copy.vhd" \
"../../../ip/LANCZOS5_0/src/buffer_ram_interfacer.vhd" \
"../../../ip/LANCZOS5_0/src/lanczos_sum.vhd" \
"../../../ip/LANCZOS5_0/src/frame_row_buffer_1280_720_1920_1080 copy.vhd" \
"../../../ip/LANCZOS5_0/src/LANCZOS.vhd" \

vcom -work xil_defaultlib -93  \
"../../../ip/LANCZOS5_0/sim/LANCZOS5_0.vhd" \

vlog -work xil_defaultlib \
"glbl.v"

