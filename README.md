# Low-Power CDC DSP

A streaming signal-processing system in Verilog that spans two asynchronous clock domains. Samples are filtered at 100 MHz, cross to a 10 MHz domain through an asynchronous FIFO, and leave over UART. A power controller stops the filter's clock when no data arrives.

Final project of the VLSI course (BSc Electrical Engineering, HIT, 2026). Taken through the full Quartus flow for an Intel Cyclone IV E: synthesis, place and route, static timing analysis and power analysis. As the course required, it was not loaded onto a board.

![Top level of the design](docs/rtl/system_top.png)

## At a glance

| | |
|---|---|
| **Device** | Intel Cyclone IV E, EP4CE115F29C7 |
| **Clocks** | 100 MHz (`clk_fast`) and 10 MHz (`clk_slow`), asynchronous to each other |
| **Timing** | Met in both domains: +3.526 ns setup slack at 100 MHz |
| **Size** | 433 logic elements (under 1%), 320 registers |
| **Multipliers and memory blocks** | None: the filter uses shifts and adders, the FIFO uses registers |
| **Tools** | Quartus Prime 21.1 Lite, ModelSim |

## How it works

```
             100 MHz domain              |       10 MHz domain
                                         |
data_in ──► FIR filter ──► async FIFO ───┼──► UART transmitter ──► tx_serial
                ▲                        |
        power controller                 |
     (stops the FIR clock when idle)     |
```

| Block | What it does |
|---|---|
| [`fir_4tap`](src/fir_4tap.v) | Weighted sum of the last 4 samples (coefficients 1, 2, 3, 4) in a 2-stage pipeline, using only shifts and adders |
| [`power_controller`](src/power_controller.v) | Counts 10 idle cycles, then turns off the FIR clock through `altclkctrl` |
| [`async_fifo_top`](src/async_fifo_top.v) | 16-word FIFO between the two clocks: Gray-code pointers, full and empty flags |
| [`sync_2ff`](src/sync_2ff.v) | Two-flop synchronizer that carries each pointer into the other clock domain |
| [`uart_tx_16bit`](src/uart_tx_16bit.v) | Sends each 16-bit result at 9600 baud: start bit, 16 data bits, stop bit |
| [`system_top`](src/system_top.v) | Connects the blocks and synchronizes the reset release in each clock domain |

## Clock domain crossing

The write side runs ten times faster than the read side, and the two clocks have no fixed phase relation.

- **Gray-code pointers:** only one bit changes per step, so a pointer sampled in mid-change is either the old value or the new one, never a wrong one.
- **Two-flop synchronizers:** each pointer passes through two registers in the receiving domain before it is used.
- **Full and empty flags:** each one is calculated in the domain that uses it.
- **Reset:** asserted asynchronously, released in step with each domain's own clock.
- **Constraints:** the two clocks are declared asynchronous in the [SDC file](constraints/system_top.sdc), so timing analysis covers only paths inside each domain ([report](docs/reports/clock_transfers.png)).

![Asynchronous FIFO](docs/rtl/async_fifo_top.png)

## Simulation

ModelSim waveforms from the system testbench: a burst of samples, an idle period, then a second burst.

**The filter processes a burst.** Samples `AA`, `55`, `34` give `00AA`, `01A9`, `02DC`.

![FIR filter waveform](docs/waveforms/fir_burst.png)

**The results enter the FIFO.** The write pointer steps in Gray code: 01, 03, 02.

![FIFO write waveform](docs/waveforms/fifo_write.png)

**The filter clock stops after 10 idle cycles,** while `clk_fast` keeps running for the rest of the system.

![Clock gating waveform](docs/waveforms/clock_gating.png)

**The UART sends a result** bit by bit, least significant bit first.

![UART waveform](docs/waveforms/uart_transmission.png)

## Results

**Timing** (slow 1200 mV, 85 °C model)

| Clock | Setup slack | Hold slack |
|---|---:|---:|
| `clk_fast`, 100 MHz | +3.526 ns | +0.402 ns |
| `clk_slow`, 10 MHz | +93.624 ns | +0.404 ns |

**Resources by block** (after synthesis)

| Block | Combinational | Registers |
|---|---:|---:|
| Asynchronous FIFO | 179 | 232 |
| FIR filter | 39 | 46 |
| UART transmitter | 36 | 33 |
| Power controller | 9 | 5 |
| Reset synchronizers | 0 | 4 |
| **Total** | **263** | **320** |

The FIFO takes most of the registers because its memory is built from flip-flops. Quartus kept 12 of the 16 data bits, since the largest possible filter result (2,550) fits in 12.

The original Quartus reports are in [`docs/reports`](docs/reports), and the schematics of all blocks are in [`docs/rtl`](docs/rtl).

## Repository layout

```
src/            Verilog source (files ending in _no_cg: version without clock gating)
testbench/      system testbenches
constraints/    timing constraints (SDC)
docs/rtl/       schematics from the Quartus RTL Viewer
docs/waveforms/ ModelSim waveforms
docs/reports/   Quartus reports
```
