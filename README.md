# Ethernet MAC — RMII

Verilog implementation of an Ethernet MAC for Fast Ethernet (100 Mbps) using
the RMII interface. This project was developed as part of a bachelor degree
project for the Digilent **Nexys A7-100T** FPGA board.

<p align="center">
  <img src="./IEEE_802_3_Ethernet_Frame_Format.png"
       alt="IEEE 802.3 Ethernet frame format">
</p>

## Overview

The design demonstrates Ethernet frame transmission and reception at the
MAC level. It includes a packet generator, packet receiver, Ethernet header
generator, CRC-32 processing, and synchronous FIFOs.

The implementation also supports basic ARP, ICMP, and UDP payload examples.
Board pushbuttons select the payload type or frame length, while a 7-segment
display reports the received packet count.

## Project structure

```text
rtl/verilog/       MAC, packet, CRC, and clock/reset modules
rtl/additionals/   Pushbutton and 7-segment logic
rtl/constraints/   Nexys A7-100T pin constraints
rtl/ip/            Vivado clocking IP
rtl/tb/            Ethernet transmit testbench
```

## Tools

- Xilinx Vivado
- Nexys A7-100T development board
- Ethernet-capable connection

## Vivado setup

1. Create a new RTL project for the Nexys A7-100T.
2. Add all files from `rtl/verilog/` and `rtl/additionals/`.
3. Add `rtl/ip/clk_wiz_0.xcix` and
   `rtl/constraints/Nexys-A7-100T-Master.xdc`.
4. Set `rtl/verilog/ethernet_top.v` as the top-level module.
5. Generate the bitstream and program the board.

## Pushbutton controls

| Button | Action |
| --- | --- |
| BTNC | 64-byte payload |
| BTNU | 256-byte payload |
| BTNL | UDP payload |
| BTNR | ICMP payload |
| BTND | ARP payload |

The default payload size is 128 bytes.

## Testing

`make sim` runs a self-checking Icarus Verilog testbench against the Ethernet
header builder and CRC-32 implementation. It verifies Ethernet header byte
order and the standard `123456789` CRC check vector (`0xCBF43926`).

```bash
make sim
```

The board-oriented testbench is `rtl/tb/ethernet_tx_tb.v`. It exercises clock,
reset, and pushbutton behavior but does not provide full Ethernet protocol
conformance testing.

## Scope

This is an educational implementation and is not a complete TCP/IP network
stack. Timing, protocol fields, and interoperability should be validated with
an Ethernet analyzer or packet capture system.
