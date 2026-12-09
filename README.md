# FPGA Télécran (Etch-a-Sketch)

An FPGA-based digital Etch-a-Sketch ("Télécran") implemented in VHDL/Verilog for Intel/Altera Cyclone V, featuring quadrature rotary encoder input, dual-port RAM framebuffer, and HDMI video output.

## Architecture

- **Top-level (`telecran.vhd`)**: Connects the quadrature encoders, dual-port RAM framebuffer, PLLs, I²C HDMI configuration, and HDMI controller.
- **Quadrature Encoders (`encodeur.vhd`, `encoder_handler.vhd`)**: Edge-detection and debouncing logic for X/Y rotary encoders, with testbench (`encoder_handler_tb.vhd`).
- **Framebuffer (`dpram.vhd`)**: Dual-port RAM storing the pixel grid for simultaneous drawing and display readout.
- **HDMI Output (`hdmi_controler.vhd`, `i2c/`, `pll/`)**: Video timing generator, PLL clock generation, and I²C configuration for the ADV7513 HDMI transmitter.

## Repository Structure

- `telecran.vhd` — Top-level entity
- `encodeur.vhd`, `encoder_handler.vhd`, `encoder_handler_tb.vhd` — Encoder interface and testbench
- `dpram.vhd` — Dual-port RAM framebuffer
- `hdmi_controler.vhd` — HDMI timing and pixel readout
- `i2c/` — I²C controller and HDMI transmitter configuration
- `pll/` — Quartus PLL IP cores
- `telecran.qpf`, `telecran.qsf`, `telecran.sdc` — Quartus Prime project, pinout, and timing constraints
- `README_ENCODERS.md`, `EDGE_DETECTION_EXPLAINED.md` — Design notes

## Build & Simulation

1. Open `telecran.qpf` in Intel Quartus Prime.
2. Run Analysis & Synthesis, Fitter, and Assembler to generate the `.sof` bitstream.
3. Program the target FPGA board via Quartus Programmer.
4. For simulation, compile `encoder_handler.vhd` and `encoder_handler_tb.vhd` in ModelSim/Questa.
