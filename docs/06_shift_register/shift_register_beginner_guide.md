# Shift Register: Beginner Guide

This guide explains the current <code>shift_register</code> RTL in simple terms. It follows the code in <code>apb-spi-master-ip/rtl/shift_register.v</code> and shows how the block connects to the SPI master.

![Shift-register inputs and outputs](shift_register_block_diagram.svg)

## 1. What this block does

Think of this block as two small jobs happening together:

1. It takes an 8-bit byte from the master and sends it to the peripheral **one bit at a time** on <code>mosi_out</code>.
2. It takes bits arriving one at a time from the peripheral on <code>miso_in</code> and puts them together into an 8-bit byte.

SPI sends and receives at the same time. While the master sends one bit on MOSI, it can receive one bit on MISO.

The RTL calls this a “shift register,” but the current code mostly uses a bit number to select a bit in a byte. For example, it reads <code>shift_reg[count]</code> to choose the next MOSI bit and writes <code>temp_reg[count2]</code> to save a received MISO bit.

## 2. Where it fits

The baud-rate generator makes short timing flags. The shift register uses those flags as **PCLK enables**: a flag tells it when to send or save a bit. The flag is not a separate clock.

The slave-select control block supplies <code>ss_in</code>. In this design, <code>ss_in = 0</code> means the peripheral is selected and a transfer is active.

In the current shifter, when <code>cpha_in</code> equals <code>cpol_in</code>, it listens to the rising-edge flags. When they differ, it listens to the falling-edge flags. The baud generator creates the flags; this block only chooses which ones to use.

![Sending and receiving flow](shift_register_send_receive_flow.svg)

## 3. Ports in simple words

These are the port names in the current <code>shift_register</code> module. Keep the spellings exact when connecting the module.

### Inputs

| Port | Width | Simple meaning |
|---|---:|---|
| <code>pclk</code> | 1 | The fast internal clock. The block checks its controls on each rising edge of this clock. |
| <code>preset_n</code> | 1 | Active-low reset. <code>0</code> resets the block; <code>1</code> lets it operate. |
| <code>ss_in</code> | 1 | Active-low peripheral select. <code>0</code> means selected; <code>1</code> means not selected. |
| <code>send_data_in</code> | 1 | When high at a PCLK edge, load the byte on <code>data_miso_in</code> into the transmit register. |
| <code>data_miso_in</code> | 8 | The whole byte to send out on MOSI. Despite the name, this is the transmit-byte input in this RTL. |
| <code>lsbfe_in</code> | 1 | Chooses bit order: <code>1</code> sends/receives least-significant bit first; <code>0</code> selects most-significant-bit-first logic. |
| <code>cpha_in</code>, <code>cpol_in</code> | 1 each | SPI clock-format settings used to choose which timing flag the block follows. |
| <code>mosi_send_sclk_in</code> | 1 | Timing flag used by this RTL for the rising-SCLK send case. |
| <code>mosi_send_sclk0_in</code> | 1 | Timing flag used by this RTL for the falling-SCLK send case. |
| <code>miso_receive_sck_in</code> | 1 | Timing flag used for the rising-SCLK receive case. The port has <code>sck</code> in its name; that spelling is in the RTL. |
| <code>miso_receive_sclk0_in</code> | 1 | Timing flag used for the falling-SCLK receive case. |
| <code>miso_in</code> | 1 | The serial bit coming from the peripheral. |
| <code>receive_data_in</code> | 1 | Makes the stored receive byte visible on <code>data_miso_out</code> while high. It does not itself sample MISO. |

### Outputs

| Port | Width | Simple meaning |
|---|---:|---|
| <code>mosi_out</code> | 1 | The serial bit the master sends to the peripheral. |
| <code>data_miso_out</code> | 8 | The saved receive byte when <code>receive_data_in</code> is high; otherwise this RTL outputs <code>8'b0</code>. |

## 4. Sending one byte

1. The master puts a byte on <code>data_miso_in</code>.
2. When <code>send_data_in</code> is high on a rising <code>pclk</code> edge, the block copies all eight bits into <code>shift_reg</code>.
3. When the selected MOSI timing flag is seen while <code>ss_in</code> is low, the block puts one selected bit on <code>mosi_out</code>.
4. <code>lsbfe_in</code> chooses which bit index is selected first.

For the byte <code>8'b10110010</code>:

- LSB first reads indexes <code>0, 1, 2, 3, 4, 5, 6, 7</code>, so the bit values sent are <code>0, 1, 0, 0, 1, 1, 0, 1</code>.
- MSB first is intended to read indexes <code>7, 6, 5, 4, 3, 2, 1, 0</code>, so the values are <code>1, 0, 1, 1, 0, 0, 1, 0</code>.

The first bit's exact time also depends on the timing flags from the baud-rate generator.

## 5. Receiving one byte

1. The peripheral places a serial bit on <code>miso_in</code>.
2. A receive timing flag tells the block when to save that bit.
3. The block writes the bit into <code>temp_reg</code> at the position selected by its receive counter.
4. When <code>receive_data_in</code> goes high, <code>data_miso_out</code> shows <code>temp_reg</code>. When it is low, <code>data_miso_out</code> becomes zero.

<code>receive_data_in</code> is therefore an **output visibility control** in this RTL. The sample timing comes from <code>miso_receive_sck_in</code> or <code>miso_receive_sclk0_in</code>.

The send and receive paths run in separate clocked blocks, so they can send and receive during the same SPI transfer.

## 6. Bit order shown as indexes

![Bit indexes used by the transmit and receive counters](shift_register_bit_order.svg)

The transmit indexes follow the requested order in the normal sequence. The receive MSB-first path does not currently follow the normal descending sequence; the diagram marks what the code does.

## 7. What the current code actually does

These are code observations, not assumptions about what the block was intended to do.

### The 3-bit counters wrap around

<code>count</code>, <code>count1</code>, <code>count2</code>, and <code>count3</code> are all 3 bits wide. They can hold only <code>0</code> through <code>7</code>.

- <code>count &lt;= 3'd7</code> is always true for a 3-bit unsigned counter.
- <code>count1 &gt;= 3'd0</code> and <code>count3 &gt;= 3'd0</code> are also always true.

So these checks do not stop a counter after eight bits. Incrementing past 7 wraps to 0; decrementing below 0 wraps to 7. The transmit path can repeat the byte's bit positions while <code>ss_in</code> stays low. There is no separate “byte complete” stop in these counter checks.

The transmit counters are set on reset, but they are not reset when <code>ss_in</code> goes high. If a transfer stops partway through a byte, the next selected transfer can continue from the saved bit index.

### The receive MSB-first counter has a sequence problem

For <code>lsbfe_in = 0</code>, the receive path writes to <code>temp_reg[count3]</code> but increments <code>count3</code>. While <code>ss_in</code> is high, the code sets <code>count3</code> to 7. If it has had that idle clock, the receive indexes go <code>7, 0, 1, 2, 3, 4, 5, 6</code>; expected MSB-first byte order would normally go <code>7, 6, 5, 4, 3, 2, 1, 0</code>.

### Deselect does not clear the entire receive byte

When <code>ss_in</code> is high, the code clears only the bits at the current <code>count2</code> and <code>count3</code> indexes, then resets those counters. It does not clear all eight <code>temp_reg</code> bits in that branch. Old bits can remain stored until overwritten. <code>data_miso_out</code> is hidden as zero whenever <code>receive_data_in</code> is low.

### A repeated reset assignment

The reset branch assigns <code>temp_reg &lt;= 8'b0;</code> twice. The second assignment has no additional effect; one assignment is enough.

## 8. Integration issue: instance port names

The module's actual port names are <code>preset_n</code>, <code>ss_in</code>, <code>cpha_in</code>, and <code>cpol_in</code>. The current named-port connections in both <code>rtl/spi_top.v</code> and the active <code>tb/shift_register_tb.v</code> instead use <code>.P_aalreset</code>, <code>.ss</code>, <code>.cpha</code>, and <code>.cpol</code> for the shift-register instance.

Named port connections must match the port names declared by the module. These four names do not match, so the shift-register instance is expected to fail elaboration in a simulator until those connections are aligned. This guide does not edit the RTL or its instances.

The top-level connections otherwise show the intended data path:

- <code>data_mosi</code> from the APB side is connected to <code>data_miso_in</code> (the byte to transmit).
- The external peripheral's <code>miso</code> wire is connected to <code>miso_in</code>.
- <code>mosi_out</code> drives the external <code>mosi</code> pin.
- The receive byte <code>data_miso_out</code> goes back to the APB side as <code>data_miso</code>.
- The baud generator's four timing flags connect to the matching shifter timing inputs.

One related point to review in the baud generator: its comments say MOSI changes on the edge opposite the MISO sample edge, but the current MOSI flag conditions use the same CPOL/CPHA edge selection as the MISO sample flags. The shifter follows the flags it receives; it cannot correct that upstream selection.

## 9. Quick meanings

| Name | Think of it as |
|---|---|
| <code>shift_reg</code> | The byte waiting to be sent, one selected bit at a time. |
| <code>temp_reg</code> | The byte being filled from received MISO bits. |
| <code>mosi_out</code> | One outgoing bit at a time. |
| <code>miso_in</code> | One incoming bit at a time. |
| <code>*_sclk*</code> inputs | PCLK timing flags that say “send/save a bit now.” |
| <code>ss_in = 0</code> | The peripheral is selected. |
| <code>receive_data_in = 1</code> | Show the saved byte on <code>data_miso_out</code>. |

## 10. Plain-language summary

The block loads a whole byte, sends its bits one at a time on MOSI, and saves incoming MISO bits into another byte. MOSI sending and MISO receiving happen together. The baud generator's flags tell it when to work, and <code>ss_in</code> tells it whether the peripheral is selected.

The present RTL has integration port-name mismatches and counter/receive-order issues described above. Those should be addressed before treating the block as a verified byte-transfer implementation.
