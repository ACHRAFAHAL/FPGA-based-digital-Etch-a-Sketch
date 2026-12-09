# FPGA Télécran (Etch-a-Sketch)

An FPGA-based digital Etch-a-Sketch ("Télécran") implemented in VHDL/Verilog for Intel/Altera Cyclone V, featuring quadrature rotary encoder input, dual-port RAM framebuffer, and 720×480 HDMI video output.

## Architecture

- **Top-level (`telecran.vhd`)**: Connects the quadrature encoders, dual-port RAM framebuffer, PLLs, I²C HDMI configuration, and HDMI controller.
- **Quadrature Encoders (`encodeur.vhd`, `encoder_handler.vhd`)**:
  - Two-stage D-flip-flop synchronizer (`a_sync0 → a_sync1`, `b_sync0 → b_sync1`) to prevent metastability.
  - Configurable clock-enable tick (`DIVIDER`) for debouncing/noise filtering.
  - 4-state quadrature edge-detection logic (rising/falling edges on A and B) to increment/decrement X and Y coordinates.
  - Verified in ModelSim (`encoder_handler_tb.vhd`) for both clockwise (`00 → 10 → 11 → 01 → 00`) and counter-clockwise (`00 → 01 → 11 → 10 → 00`) sequences.
- **Framebuffer (`dpram.vhd`)**: Dual-port RAM storing the pixel grid for simultaneous drawing and display readout.
- **HDMI Output (`hdmi_controler.vhd`, `i2c/`, `pll/`)**:
  - 720×480 video timing generator (`s_x_counter` 0–719, `s_y_counter` 0–479) with 24-bit RGB output (`o_hdmi_tx_d[23:0]`).
  - PLL clock generation and I²C configuration (`I2C_HDMI_Config.v`) for the ADV7513 HDMI transmitter.

## Results & Verification

<!-- Save exported figures from the lab reports into docs/ and uncomment below:
### Encoder Simulation (ModelSim)
![Encoder Simulation](docs/encoder_sim.png)

### RTL Schematics (Quartus)
![Encoder RTL](docs/encoder_rtl.png)

### HDMI 720x480 Test Pattern
![HDMI Test Pattern](docs/hdmi_test_pattern.png)
-->

- **Encoder Simulation**: Confirmed bidirectional quadrature counting on 10-bit counters in ModelSim.
- **Hardware Test**: Validated rotary encoder direction detection on onboard LEDs and 720×480 RGB gradient test pattern + live Etch-a-Sketch drawing over HDMI.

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
