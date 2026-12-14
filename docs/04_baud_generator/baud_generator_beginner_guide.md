# Baud-Rate Generator: Beginner Guide

This guide describes the current local RTL in [`rtl/Baud_Rate_Generator_block.v`](../../rtl/Baud_Rate_Generator_block.v) and its testbench in [`tb/Baud_Rate_Generator_tb.v`](../../tb/Baud_Rate_Generator_tb.v). It separates what the RTL currently does from the standard SPI timing it is intended to support.

**Important:** the current MOSI update conditions do not match the guide's opposite-edge explanation. The mismatch is called out below and in the waveform diagrams; the RTL has not been changed as part of this documentation update.

## 1. What the block does

The baud-rate generator divides the fast internal `pclk` into the slower serial clock `sclk_o`. The SPI master uses that serial clock to send bits to a peripheral on MOSI and receive bits from it on MISO.

The peripheral does not create its own SPI clock. The master drives SCLK, and both devices use its edges to coordinate the bit transfer.

## 2. Current module ports

These names and widths match the current module declaration.

### Inputs

| Port | Width | What it is for |
|---|---:|---|
| `pclk` | 1 | Fast system clock. The counter and flags update on its rising edge. |
| `P_aalreset` | 1 | Active-low asynchronous reset. At 0, the counter clears and SCLK goes to CPOL. |
| `ss` | 1 | Active-low peripheral select. The transfer is selected when `ss=0`. |
| `sppr` | 3 | Prescaler field used to calculate the baud divisor. |
| `spr` | 3 | Rate-selection field used to calculate the baud divisor. |
| `cpol` | 1 | Selects SCLK's idle level: 0 is low, 1 is high. |
| `cpha` | 1 | Selects which SCLK edge is used to sample data. |
| `spiswai` | 1 | In WAIT mode, 1 prevents this block from running the transfer clock. |
| `spi_mode_i` | 2 | Operating state: `RUN=00`, `WAIT=01`, `STOP=10`. |

### Outputs

| Port | Width | What it means in the current RTL |
|---|---:|---|
| `sclk_o` | 1 | Serial clock output. It returns to the `cpol` idle level when inactive. |
| `BaudRateDivisor` | 12 | The calculated divider value `D`. |
| `miso_sample_on_sclk_rising_o` | 1 | One-`pclk`-cycle flag for sampling receive data at a rising SCLK edge. |
| `miso_sample_on_sclk_falling_o` | 1 | One-`pclk`-cycle flag for sampling receive data at a falling SCLK edge. |
| `mosi_update_on_sclk_rising_o` | 1 | One-`pclk`-cycle flag intended to update send data at a rising SCLK edge. |
| `mosi_update_on_sclk_falling_o` | 1 | One-`pclk`-cycle flag intended to update send data at a falling SCLK edge. |

The four timing outputs are **enable flags**, not extra clocks. The shifters continue to use `pclk`; a flag tells a shifter when to handle a bit.

![Current Baud_Rate_Generator_block ports](baud-rate-generator-architecture.svg)

## 3. How the divider makes SCLK

The current RTL calculates:

```text
D = (sppr + 1) x 2^(spr + 1)
```

The counter reaches `(D/2)-1` once per half-period. At that point, the RTL toggles `sclk_o` and clears the counter. Therefore, one complete SCLK period uses `D` PCLK cycles:

```text
SCLK frequency = pclk frequency / D
```

For 3-bit `sppr` and `spr`, `D` ranges from 2 through 2048, which fits in the 12-bit `BaudRateDivisor` output.

When `P_aalreset=0`, or when a transfer is inactive, the counter is cleared and `sclk_o` is set to `cpol`.

## 4. When the current RTL allows a transfer

The code uses this condition:

```verilog
assign transfer_active = !ss &&
                         ((spi_mode_i == RUN) ||
                          ((spi_mode_i == WAIT) && !spiswai));
```

In simple words:

- `ss` must be 0, meaning the peripheral is selected.
- In `RUN`, the transfer can run. `spiswai` does not gate RUN in this expression.
- In `WAIT`, the transfer can run only when `spiswai=0`.
- In `STOP` or another state, the transfer is inactive.

This expression is grouped correctly; the older guide's operator-precedence warning did not describe the current RTL.

## 5. CPOL, CPHA, and the edge-flag mismatch

Standard SPI uses one edge to sample data and the opposite edge to prepare the next data bit. The standard mode mapping is:

| Mode | CPOL | CPHA | Standard MISO sample edge | Standard MOSI update edge |
|---:|---:|---:|---|---|
| 0 | 0 | 0 | Rising | Falling |
| 1 | 0 | 1 | Falling | Rising |
| 2 | 1 | 0 | Falling | Rising |
| 3 | 1 | 1 | Rising | Falling |

The MISO flag conditions in the current RTL match the standard sample edges. The MOSI conditions currently use the **same mode/edge selections** as the MISO conditions:

| Modes | MISO flag selected by current code | MOSI flag selected by current code | Standard MOSI edge |
|---|---|---|---|
| 0 and 3 (`cpol == cpha`) | Rising | Rising | Falling |
| 1 and 2 (`cpol != cpha`) | Falling | Falling | Rising |

That means the present MOSI conditions do not implement the opposite-edge behavior described by the comments. The `count` comparison for MOSI is also one PCLK count earlier: it uses `(D/2)-2`, while SCLK and MISO use `(D/2)-1`. The early flag may be intended to account for a PCLK-clocked shifter seeing a registered enable on the next PCLK, but it does not fix the edge-selection mismatch.

The waveform below shows **standard SPI timing** and includes a warning about this current RTL mismatch.

![Standard SPI CPOL and CPHA waveform reference](spi-cpol-cpha-waveform-guide.svg)

The standard sample/change edge mapping is also summarized in [Microchip's SPI transfer-mode table](https://onlinedocs.microchip.com/oxy/GUID-A9964E93-D46C-42E6-98D2-4ED783ABB2CE-en-US-2/GUID-0E901CC4-8D8D-458D-8FF5-8898F0C41259.html).

## 6. Current testbench example

The testbench toggles `pclk` every `#5`, so one full PCLK period is 10 simulator time units. The testbench does not declare a `timescale`; if the simulator uses nanoseconds, that is a 10 ns period and 100 MHz PCLK.

It sets `sppr=3'b001` and `spr=3'b010`:

```text
D = (1 + 1) x 2^(2 + 1) = 16
```

At 100 MHz PCLK, this gives `sclk_o = 100 MHz / 16 = 6.25 MHz`. Without a declared time unit, treat 6.25 MHz as an example for a 1 ns simulator unit, not a guaranteed time scale.

The testbench's mode task sets `spi_mode_i=2'b00` before each selected transfer, which matches `RUN`. Its initialization task briefly assigns `2'b01` with a `RUN` comment; in the RTL, `2'b01` means `WAIT`, not `RUN`.

The mode task keeps `ss=0` while it changes CPOL/CPHA, so the four settings run back-to-back under one continuous selection rather than as four separate selected transfers.

## 7. Functional flow

![Current baud generator control and flag flow](baud_generator_flowchart.svg)

The flowchart follows the current RTL: reset and transfer gating, the SCLK counter check, and the separate MISO/MOSI flag checks.

## 8. Current review findings

1. **MOSI edge selection conflicts with the stated intent.** It currently selects the same edge type as MISO sampling. To follow standard SPI timing, the MOSI mode/edge conditions need review.
2. **Minimum-divisor case needs handling.** At `D=2`, `(D/2)-2` is `-1`; the unsigned counter cannot reach that value, so the MOSI update flag may never pulse.
3. **No `SPE` or `MSTR` input exists.** This module cannot itself gate clocking based on SPI enable or master mode; those checks must be provided elsewhere if required.
4. **The testbench is a stimulus example, not a checker.** It exercises CPOL/CPHA combinations but has no assertions that verify the expected SCLK or flag edges.

## 9. Quick answers

**What is the baud-rate generator?** It divides `pclk` into `sclk_o` and creates timing flags for the SPI shifters.

**Does the peripheral choose the SCLK speed?** No. The SPI master supplies SCLK; software programs `sppr` and `spr` to choose its rate.

**Are sending and receiving simultaneous?** Yes. MOSI carries a bit from master to peripheral while MISO carries a bit back. Both sides read their incoming bits on the selected sample edge; the transmit data should be prepared on the opposite edge.

**Do CPOL and CPHA change the SCLK frequency?** No. `sppr` and `spr` set the divisor. `cpol` and `cpha` set the idle level and edge choices.

## Terms

| Term | Simple meaning |
|---|---|
| `pclk` | Fast internal clock used by this block. |
| `sclk_o` | Serial clock sent to the SPI peripheral. |
| `D` | `BaudRateDivisor`, the PCLK-cycle count for one full SCLK period. |
| `sppr`, `spr` | Baud-rate register fields that set `D`. |
| `cpol` | SCLK idle level: low or high. |
| `cpha` | Chooses which SCLK edge samples data. |
| MISO | Receive-data wire: peripheral to master. |
| MOSI | Send-data wire: master to peripheral. |
| Timing flag | A one-PCLK-cycle enable for a shifter, not a clock. |
