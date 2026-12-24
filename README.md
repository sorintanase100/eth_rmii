# Ethernet MAC implementation with RMII

A Verilog implementation of Ethernet frame generation and reception for 100 Mbps
Fast Ethernet using the RMII interface. This project was developed as part of a
bachelor degree project and targets the Digilent Nexys A7-100T board.

<p align="center">
  <img src="./IEEE_802_3_Ethernet_Frame_Format.png"
       alt="IEEE 802.3 Ethernet frame format">
</p>

## Features

- Ethernet MAC frame generation and reception
- RMII transmit and receive datapaths
- Preamble, start-frame delimiter, header, payload, and FCS handling
- CRC-32 generation and checking
- ARP request generation and ARP reply handling
- Basic ICMP and UDP payload generation
- Pushbutton-controlled payload type and frame length
- 7-segment display for received valid packet counts
- Synchronous FIFO buffering
- Simulation testbench for the Ethernet transmit path

## Hardware requirements

- Digilent Nexys A7-100T
- Ethernet RJ-45 connection
- Xilinx Vivado
- An FPGA clocked at 100 MHz

The supplied constraints file is
[`rtl/constraints/Nexys-A7-100T-Master.xdc`](rtl/constraints/Nexys-A7-100T-Master.xdc).

## Repository layout

```text
rtl/
  additionals/
    buttons.v            Pushbutton packet controls
    Seg_7_Display.v      7-segment packet counter output
  constraints/
    Nexys-A7-100T-Master.xdc
  ip/
    clk_wiz_0.xcix       Vivado clocking IP
  tb/
    ethernet_tx_tb.v     Top-level transmit testbench
  verilog/
    ethernet_top.v       Top-level RMII integration
    packet_gen.v         Ethernet transmit state machine
    packet_recv.v        Ethernet receive state machine
    eth_header_gen.v     Ethernet header construction
    crc_gen.v            CRC-32 generation/checking
    arp_gen.v
    arp_recv.v
    endian_switch.v
    eth_rst_gen.v
    rst_gen.v
    my_fifo.v
```

## Build and run in Vivado

1. Create a new RTL project for the **Nexys A7-100T**.
2. Add every Verilog file under `rtl/verilog/` and `rtl/additionals/`.
3. Add `rtl/ip/clk_wiz_0.xcix` as an existing Vivado IP.
4. Add `rtl/constraints/Nexys-A7-100T-Master.xdc`.
5. Set `rtl/verilog/ethernet_top.v` as the top module.
6. Generate the bitstream and program the Nexys A7.

The top module is clocked by the board's 100 MHz oscillator. Reset is mapped to
the board reset button. Ethernet PHY reset and RMII signals are mapped in the
constraints file.

## Packet controls

The payload mode is selected from the board pushbuttons:

| Button | Function |
| --- | --- |
| BTNC | 64-byte payload |
| BTNU | 256-byte payload |
| BTNL | UDP payload |
| BTNR | ICMP payload |
| BTND | ARP payload |

When no protocol mode is selected, the default payload length is 128 bytes.
Frames are generated periodically by the top module and are transmitted through
the PHY using RMII.

## Simulation

`rtl/tb/ethernet_tx_tb.v` provides a basic Verilog testbench. It generates the
system clock and reset and exercises the pushbutton packet selections.

The testbench is intended as a starting point for simulation and is not a
self-checking Ethernet conformance suite.

## Project status

This is an educational MAC-layer design, not a complete or production-ready
Ethernet implementation. It does not include a complete TCP/IP network stack,
MDIO PHY configuration, or guaranteed interoperability with every network host
or switch. Verify timing, frame behavior, and protocol fields with a logic
analyzer or packet capture tool before use.
