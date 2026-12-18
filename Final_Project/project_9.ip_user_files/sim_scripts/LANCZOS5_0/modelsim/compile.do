vlib modelsim_lib/work
vlib modelsim_lib/msim

vlib modelsim_lib/msim/xpm
vlib modelsim_lib/msim/blk_mem_gen_v8_4_7
vlib modelsim_lib/msim/xil_defaultlib

vmap xpm modelsim_lib/msim/xpm
vmap blk_mem_gen_v8_4_7 modelsim_lib/msim/blk_mem_gen_v8_4_7
vmap xil_defaultlib modelsim_lib/msim/xil_defaultlib

vlog -work xpm  -incr -mfcu  -sv \
"E:/Vivado/Xilinx/Vivado/2023.2/data/ip/xpm/xpm_cdc/hdl/xpm_cdc.sv" \
"E:/Vivado/Xilinx/Vivado/2023.2/data/ip/xpm/xpm_memory/hdl/xpm_memory.sv" \

vcom -work xpm  -93  \
"E:/Vivado/Xilinx/Vivado/2023.2/data/ip/xpm/xpm_VCOMP.vhd" \

vlog -work blk_mem_gen_v8_4_7  -incr -mfcu  \
"../../../ipstatic/simulation/blk_mem_gen_v8_4.v" \

vlog -work xil_defaultlib  -incr -mfcu  \
"../../../ip/LANCZOS5_0/src/blk_mem_gen_0/sim/blk_mem_gen_0.v" \

vcom -work xil_defaultlib  -2008  \
"../../../ip/LANCZOS5_0/src/pixel_data_type copy.vhd" \
"../../../ip/LANCZOS5_0/src/buffer_ram_interfacer.vhd" \
"../../../ip/LANCZOS5_0/src/lanczos_sum.vhd" \
"../../../ip/LANCZOS5_0/src/frame_row_buffer_1280_720_1920_1080 copy.vhd" \
"../../../ip/LANCZOS5_0/src/LANCZOS.vhd" \

vcom -work xil_defaultlib  -93  \
"../../../ip/LANCZOS5_0/sim/LANCZOS5_0.vhd" \

vlog -work xil_defaultlib \
"glbl.v"

