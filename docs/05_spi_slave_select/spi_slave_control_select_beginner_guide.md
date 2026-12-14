# SPI Slave-Select Control: Beginner Guide

This guide explains the current RTL in [`rtl/spi_slave_control_select.v`](../../rtl/spi_slave_control_select.v), its testbench in [`tb/spi_slave_control_select_tb.v`](../../tb/spi_slave_control_select_tb.v), and where the block connects in [`rtl/spi_top.v`](../../rtl/spi_top.v). It describes what the code does today, including details that may differ from the intended transfer timing.

## 1. What this block does

Think of `ss` as a gate for the SPI peripheral. When `ss` is low, the peripheral is selected and the SPI transfer is in progress. When it is high, the peripheral is not selected.

This block does not send or receive the bits itself. It controls the select signal, counts how long a byte transfer should take, and raises a short completion signal when the count finishes.

**Naming note:** `receive_data_out` sounds like it contains received data, but it is only a one-`Pclk`-cycle completion flag. The received byte is handled by the shift register and APB interface.

![Current SPI slave-select control block interface](spi-slave-select-architecture.svg)

## 2. Ports in the current module

These names and widths match `spi_slave_control_select.v` exactly.

### Inputs

| Port | Width | Simple meaning |
|---|---:|---|
| `Pclk` | 1 | Fast clock used by the counter and registered outputs. |
| `Preset_n` | 1 | Active-low asynchronous reset. At 0, the block becomes idle. |
| `mstr_in` | 1 | Must be 1 for this block to select the peripheral. |
| `spiswai_in` | 1 | In WAIT mode, 1 pauses this block. It does not stop RUN mode here. |
| `spi_mode_in` | 2 | State code: RUN is `00`, WAIT is `01`, STOP is `10`. |
| `send_data_in` | 1 | Starts/restarts the select window when high. A one-cycle pulse is expected; holding it high keeps restarting the count. |
| `BaudRateDivisor` | 12 | Number of `Pclk` cycles in one complete SCLK period, supplied by the baud generator. |

### Outputs

| Port | Width | Simple meaning |
|---|---:|---|
| `ss` | 1 | Active-low peripheral select: 0 means selected, 1 means idle. |
| `tip_out` | 1 | “Transfer in progress” flag. It is always the inverse of `ss`. |
| `receive_data_out` | 1 | One-`Pclk`-cycle completion pulse; it is not a data bit or byte. |

## 3. The short version

1. Reset or an inactive state puts `ss` high and clears the internal receive marker.
2. The block is allowed to run only when `mstr_in=1` and the mode is RUN, or it is WAIT with `spiswai_in=0`.
3. When `send_data_in=1` during an allowed state, the block sets `ss=0` and starts `count` at zero.
4. After `send_data_in` goes low, the counter counts toward `target = 8 * BaudRateDivisor`.
5. At the end, `ss` returns high and `receive_data_out` pulses for one `Pclk` cycle.

The output `tip_out` is simply `~ss`, so it is high while `ss` is low.

## 4. When the block is allowed to run

The RTL uses this condition:

```verilog
mstr_in && ((spi_mode_in == 2'b00) ||
            (!spiswai_in && spi_mode_in == 2'b01))
```

| `mstr_in` | `spi_mode_in` | `spiswai_in` | What this block does |
|---:|---|---:|---|
| 0 | Any | Any | Idle; `ss=1`. |
| 1 | RUN (`00`) | 0 or 1 | Allowed to run. `spiswai_in` is ignored in RUN. |
| 1 | WAIT (`01`) | 0 | Allowed to run. |
| 1 | WAIT (`01`) | 1 | Paused; `ss=1`. |
| 1 | STOP (`10`) or another code | Any | Idle; `ss=1`. |

These state values match the RUN, WAIT, and STOP encodings in the APB interface RTL.

## 5. How the counter controls the select signal

The code calculates:

```text
target = 8 * BaudRateDivisor
```

The baud generator's divisor is the number of `Pclk` cycles in one complete SCLK period. Eight complete SCLK periods are used for an 8-bit SPI byte, so the target is eight times that divisor. For example, when `BaudRateDivisor=4`, `target=32`.

After the start pulse, the RTL increments `count` while its old value is less than or equal to `target-1`. When the old count is `target-1`, it sets an internal marker named `rcv`. On the next `Pclk` edge, it sees that the count has reached `target`, raises `ss`, and copies the previous `rcv` value into `receive_data_out`.

Because of that final check, with a one-cycle `send_data_in` pulse, the select signal stays low through the edge that changes the count to `target`; it returns high on the following `Pclk` edge. The low interval therefore includes a terminal-check cycle beyond the `target` count. If `send_data_in` is held high for multiple cycles, each high cycle resets the count and extends the selected time.

`BaudRateDivisor` should stay unchanged for the whole transfer. The target is a live calculation, so changing the divisor while counting can change when the comparison succeeds.

![Current select and completion timing](spi-slave-select-timing.svg)

## 6. What each output tells the rest of the design

- **`ss`** goes to the peripheral-select output and is also used by the baud generator and shift register to coordinate the transfer.
- **`tip_out`** is high whenever `ss` is low. The APB interface uses it as the “transfer in progress” status.
- **`receive_data_out`** is made from the internal `rcv` marker, one `Pclk` edge later. In `spi_top.v`, it tells the shift register/APB path when the received byte is ready to be captured. The byte itself travels on the data bus from the shift register.

![Slave-select control decisions in the current RTL](spi-slave-select-flowchart.svg)

## 7. What the current testbench covers

The testbench applies one scenario:

- `Pclk` toggles every `#5`, so its full period is 10 simulator time units. There is no `timescale` directive, so those units are not guaranteed to mean nanoseconds.
- It sets `mstr_in=1`, `spi_mode_in=WAIT (01)`, and `spiswai_in=0`, which allows the block to run.
- It sets `BaudRateDivisor=4`, making `target=32`.
- It pulses `send_data_in` for one Pclk interval, waits, then ends the simulation.

This is a waveform stimulus example, not an automated checker. It does not assert that outputs have the expected values, and it does not exercise RUN, STOP, `mstr_in=0`, WAIT with `spiswai_in=1`, or a reset during a transfer.

## 8. Current review notes

1. **`receive_data_out` is a confusing name.** The signal is a one-cycle “byte complete / receive ready” event, not received data. The name is kept here because it is the existing RTL port.
2. **The select window has a terminal-check cycle.** The code increments through `target`, then deasserts `ss` on the next active Pclk edge. Confirm this extra cycle is intended for the system timing.
3. **`send_data_in` is a level-sensitive restart.** Each Pclk edge where it is high resets `count` to zero and keeps `ss` low. Use a short pulse unless a longer start/hold is intended.
4. **There are no output checks in the testbench.** A waveform can show behavior, but it does not automatically report a failure if timing is wrong.

## 9. Remember it simply

`send_data_in` starts the selection, `ss=0` means “peripheral selected,” `tip_out=1` means “transfer active,” and `receive_data_out` is a brief “byte finished” flag.
