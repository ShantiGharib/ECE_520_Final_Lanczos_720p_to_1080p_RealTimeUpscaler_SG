# ECE_520_Final_Lanczos_720p_to_1080p_RealTimeUpscaler_SG
# Overview
    This project is a VHDL video pipeline that takes a 1280x720
    video stream and upscales it to 1920x1080 using a Lanczos-3
    filter. The board chosen in my specific implementation
    is the Zybo Z7-20. The input pixel clock is 74.25 MHz and
    the output pixel clock is 148.5 MHz.
    The project was split into three parts:
      part 1: no filters -- 720p to 720p.
      part 2: IP block implementation and simulation testing.
      part 3: packaging the IP block for board deployment.
    Hereafter, everything is in reference to part 3.
# Design Summary
    The design has four main blocks: a frame row buffer, a
    buffer ram interfacer, a lanczos sum module, and the top level
    that connects them to the video input and output.
    The incoming pixels are written into a block ram that is
    1280 words deep and 168 bits wide. Each word holds seven rows
    of 24 bit pixels for one column. Six rows are read as the filter
    window, and the seventh row is the one currently being written.
    The write pointer rotates through the seven row lanes.
    The buffer ram interfacer reads a column from the ram
    and reorders the lanes so the six window rows come out
    from oldest to newest.
    The output scale is 1.5x, so the filter phase repeats
    in a 5, 3, 1 pattern (in sixths of a pixel) for both rows
    and columns. The lanczos sum module uses a 324 entry look up table
    made of nine blocks of 36 weights, one block for each
    row and column phase pair. The weights are signed Q12 values stored
    in 13 bits, and each block sums to 4096.
    For each of the 36 taps, the module multiplies the 8 bit
    pixel value by its weight, then adds all 36 products with a
    six level adder tree. Products are kept at full precision until
    the end. The sums are 22 bits wide, and one shift by the Q12
    fraction is done at the root. The result is clamped to 0..255.
    The latency of the lanczos sum module is 11 clock cycles.
    The top level counts out the startup delay after the first
    vertical sync, then starts the buffer reader, the lanczos
    process, and the pixel output in order. The output has
    its own horizontal and vertical blanking generator that sends
    the pixels to the RGB2DVI block.
# Verification and Results
    I wrote a testbench for the lanczos sum module that applies
    a pixel pattern to all 36 taps and steps through a sequence of
    row and column phases and window enables. I compared the
    waveform values against a python model of the same table
    and kernel. The weight table was also checked in python against
    the Lanczos-3 formula. Every block matched to within 4 LSB
    and every block summed to 4096.
    The first valid output appears 11 clock cycles after
    the first input, which matches the expected latency.
    Early versions of the module did not match the model. The
    causes were a clamp that read the wrong bits, per tap shifts that
    dropped the fractional bits, and a table address that was
    offset by seven. These were fixed and the full window result
    matched the model.
    On the board, the video output is recognizable and much smoother
    than the earlier blocky version.
# Known Issues or Limitations
    Partial windows at the frame edges are not renormalized, so the
    borders are darker. No rounding term is added, so results are
    low by about half a level on average.
    The reader and writer run on separate clocks and are
    not realigned after the first vertical sync, so they can drift.
    The pipeline count constant in the top level may be one cycle
    off from the module latency.
    The RGB2DVI block reports negative pulse width slack
    at the 742.5 MHz serial clock on the -1 speed grade part.
    The Zybo Z7-20 can reset when powered over USB because
    of the current limit. Use the barrel jack supply.
# References
    Digilent Zybo Z7 Reference Manual
