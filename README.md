# AXI4-Lite to I2C Bridge Controller (`AXI_I2C`) — Verilog RTL

![Language](https://img.shields.io/badge/HDL-Verilog--2005-blue)
![Protocol](https://img.shields.io/badge/Bus-AXI4--Lite%20%E2%86%94%20I2C-informational)
[![License: MIT](https://img.shields.io/badge/License-MIT-yellow.svg)](LICENSE)

A **32-bit AXI4-Lite to I2C Master Bridge (`axi4_lite_top`)** in Verilog HDL combining an AXI4-Lite Master/Slave register interface (`AXI_PC/`) with an I2C Master controller (`I2C/`, `SYS_CLK_FREQ = 50 MHz`, `I2C_BUS_FREQ = 100 kHz`).

---

## Architecture & Register Map

```mermaid
flowchart LR
    USR["User Interface
start / write / addr / wr_data"] --> AXIM["axi4_lite_master
32-bit AXI4-Lite"]
    AXIM <-->|"AW / W / B / AR / R"| AXIS["axi4_lite_slave
Register Bridge"]
    AXIS <-->|"start / stop / wr / addr / tx / rx"| I2C["i2c_master
50 MHz -> 100 kHz"]
    I2C <--> BUS["sda / scl
Open-Drain I2C Bus"]
```

| Register | Offset | Purpose |
|---|---|---|
| `CONTROL` | `0x00` | Start / Stop / Read-Write trigger control |
| `STATUS` | `0x04` | I2C transfer done & ACK status |
| `TXDATA` | `0x08` | Transmit byte buffer |
| `RXDATA` | `0x0C` | Receive byte buffer |
| `ADDR` | `0x10` | 7-bit I2C slave target address |

## Repository Layout
- `AXI_PC/design/`: [`axi4_lite_top.v`](AXI_PC/design/axi4_lite_top.v), [`axi4_lite_master.v`](AXI_PC/design/axi4_lite_master.v), [`axi4_lite_slave.v`](AXI_PC/design/axi4_lite_slave.v)
- `I2C/design/`: [`i2c_master.v`](I2C/design/i2c_master.v), [`i2c_slave.v`](I2C/design/i2c_slave.v)
- `AXI_PC/tb/`: [`tb_axi4_lite_top.v`](AXI_PC/tb/tb_axi4_lite_top.v) *(compiles cleanly with Icarus Verilog; testbench FSM timeout check still under debug)*

## Compile Command
```bash
iverilog -g2005 -o sim.vvp I2C/design/i2c_master.v AXI_PC/design/axi4_lite_master.v AXI_PC/design/axi4_lite_slave.v AXI_PC/design/axi4_lite_top.v AXI_PC/tb/tb_axi4_lite_top.v
```
