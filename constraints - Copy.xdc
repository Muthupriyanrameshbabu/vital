## constraints.xdc
## Basys3 (Artix-7 XC7A35T) pin assignments
## Plant Disease Detection — OV7670 + UART

## ── System clock ──────────────────────────────────────────
set_property PACKAGE_PIN W5   [get_ports clk]
set_property IOSTANDARD  LVCMOS33 [get_ports clk]
create_clock -add -name sys_clk_pin -period 10.00 -waveform {0 5} [get_ports clk]

## ── Reset (centre button) ─────────────────────────────────
set_property PACKAGE_PIN U18  [get_ports rst]
set_property IOSTANDARD  LVCMOS33 [get_ports rst]

## ── UART TX (USB-UART bridge) ─────────────────────────────
set_property PACKAGE_PIN A18  [get_ports uart_tx_pin]
set_property IOSTANDARD  LVCMOS33 [get_ports uart_tx_pin]

## ── OV7670 — Pmod JA (camera data + control) ─────────────
## JA1 = cam_pclk
set_property PACKAGE_PIN J1   [get_ports cam_pclk]
set_property IOSTANDARD  LVCMOS33 [get_ports cam_pclk]

## JA2 = cam_href
set_property PACKAGE_PIN L2   [get_ports cam_href]
set_property IOSTANDARD  LVCMOS33 [get_ports cam_href]

## JA3 = cam_vsync
set_property PACKAGE_PIN J2   [get_ports cam_vsync]
set_property IOSTANDARD  LVCMOS33 [get_ports cam_vsync]

## JA4 = cam_data[0]
set_property PACKAGE_PIN G2   [get_ports {cam_data[0]}]
set_property IOSTANDARD  LVCMOS33 [get_ports {cam_data[0]}]

## JA7 = cam_data[1]
set_property PACKAGE_PIN H1   [get_ports {cam_data[1]}]
set_property IOSTANDARD  LVCMOS33 [get_ports {cam_data[1]}]

## JA8 = cam_data[2]
set_property PACKAGE_PIN K2   [get_ports {cam_data[2]}]
set_property IOSTANDARD  LVCMOS33 [get_ports {cam_data[2]}]

## JA9 = cam_data[3]
set_property PACKAGE_PIN H2   [get_ports {cam_data[3]}]
set_property IOSTANDARD  LVCMOS33 [get_ports {cam_data[3]}]

## JA10 = cam_data[4]
set_property PACKAGE_PIN G3   [get_ports {cam_data[4]}]
set_property IOSTANDARD  LVCMOS33 [get_ports {cam_data[4]}]

## ── OV7670 — Pmod JB (XCLK + SCCB + remaining data) ──────
## JB1 = cam_sio_c (SCCB SCL)
set_property PACKAGE_PIN A14  [get_ports cam_sio_c]
set_property IOSTANDARD  LVCMOS33 [get_ports cam_sio_c]

## JB2 = cam_sio_d (SCCB SDA — bidirectional)
set_property PACKAGE_PIN A16  [get_ports cam_sio_d]
set_property IOSTANDARD  LVCMOS33 [get_ports cam_sio_d]

## JB3 = cam_data[5]
set_property PACKAGE_PIN B15  [get_ports {cam_data[5]}]
set_property IOSTANDARD  LVCMOS33 [get_ports {cam_data[5]}]

## JB4 = cam_xclk (24MHz output to camera)
set_property PACKAGE_PIN B16  [get_ports cam_xclk]
set_property IOSTANDARD  LVCMOS33 [get_ports cam_xclk]

## JB7 = cam_data[6]
set_property PACKAGE_PIN A15  [get_ports {cam_data[6]}]
set_property IOSTANDARD  LVCMOS33 [get_ports {cam_data[6]}]

## JB8 = cam_data[7]
set_property PACKAGE_PIN A17  [get_ports {cam_data[7]}]
set_property IOSTANDARD  LVCMOS33 [get_ports {cam_data[7]}]
