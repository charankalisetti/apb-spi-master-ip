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

The slave-select control block supplies <code>ss</code>. In this design, <code>ss = 0</code> means the peripheral is selected and a transfer is active.

In the current shifter, when <code>cpha</code> equals <code>cpol</code>, it listens to the rising-edge flags. When they differ, it listens to the falling-edge flags. The baud generator creates the flags; this block only chooses which ones to use.

![Sending and receiving flow](shift_register_send_receive_flow.svg)

## 3. Ports in simple words

These are the port names in the current <code>shift_register</code> module. Keep the spellings exact when connecting the module.

### Inputs

| Port | Width | Simple meaning |
|---|---:|---|
| <code>pclk</code> | 1 | The fast internal clock. The block checks its controls on each rising edge of this clock. |
| <code>P_aalreset</code> | 1 | Active-low reset. <code>0</code> resets the block; <code>1</code> lets it operate. This spelling matches the baud generator. |
| <code>ss</code> | 1 | Active-low peripheral select. <code>0</code> means selected; <code>1</code> means not selected. |
| <code>send_data_in</code> | 1 | When high at a PCLK edge, load the byte on <code>data_miso_in</code> into the transmit register. |
| <code>data_miso_in</code> | 8 | The whole byte to send out on MOSI. Despite the name, this is the transmit-byte input in this RTL. |
| <code>lsbfe_in</code> | 1 | Chooses bit order: <code>1</code> sends/receives least-significant bit first; <code>0</code> selects most-significant-bit-first logic. |
| <code>cpha</code>, <code>cpol</code> | 1 each | SPI clock-format settings. These spellings match the baud generator. |
| <code>mosi_update_on_sclk_rising_i</code> | 1 | Input flag from the baud generator; tells the shifter when to update MOSI for a rising SCLK edge. The generator's matching output ends in <code>_o</code>. |
| <code>mosi_update_on_sclk_falling_i</code> | 1 | Input flag from the baud generator; tells the shifter when to update MOSI for a falling SCLK edge. |
| <code>miso_sample_on_sclk_rising_i</code> | 1 | Input flag from the baud generator; tells the shifter when to sample MISO for a rising SCLK edge. |
| <code>miso_sample_on_sclk_falling_i</code> | 1 | Input flag from the baud generator; tells the shifter when to sample MISO for a falling SCLK edge. |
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
3. When the selected MOSI timing flag is seen while <code>ss</code> is low, the block puts one selected bit on <code>mosi_out</code>.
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

<code>receive_data_in</code> is therefore an **output visibility control** in this RTL. The sample timing comes from <code>miso_sample_on_sclk_rising_i</code> or <code>miso_sample_on_sclk_falling_i</code>.

The send and receive paths run in separate clocked blocks, so they can send and receive during the same SPI transfer.

## 6. Bit order shown as indexes

![Bit indexes used by the transmit and receive counters](shift_register_bit_order.svg)

The transmit and receive indexes follow the selected bit order: <code>0</code> through <code>7</code> for LSB-first and <code>7</code> through <code>0</code> for MSB-first.

## 7. What the current code actually does

These are code observations, not assumptions about what the block was intended to do.

### The 3-bit counters wrap around

<code>count</code>, <code>count1</code>, <code>count2</code>, and <code>count3</code> are all 3 bits wide. They can hold only <code>0</code> through <code>7</code>.

The counters advance once per timing flag and naturally wrap after eight bit positions. They reset at the start of a new transfer; the MSB-first receive counter counts downward from bit 7 to bit 0. When <code>ss</code> goes high, the completed receive byte is kept for APB to read. A new <code>send_data_in</code> clears it for the next transfer.

## 8. Integration issue: instance port names

The shifter now uses <code>pclk</code>, <code>P_aalreset</code>, <code>ss</code>, <code>cpha</code>, and <code>cpol</code>, matching the corresponding baud-generator names. Its four timing inputs use the same names as the baud generator's outputs, with <code>_i</code> for the shifter inputs and <code>_o</code> for the generator outputs.

The top-level connections otherwise show the intended data path:

- <code>data_mosi</code> from the APB side is connected to <code>data_miso_in</code> (the byte to transmit).
- The external peripheral's <code>miso</code> wire is connected to <code>miso_in</code>.
- <code>mosi_out</code> drives the external <code>mosi</code> pin.
- The receive byte <code>data_miso_out</code> goes back to the APB side as <code>data_miso</code>.
- The baud generator's four timing outputs connect to the shifter inputs with matching names: for example, <code>miso_sample_on_sclk_rising_o</code> connects to <code>miso_sample_on_sclk_rising_i</code>.
- The slave-select block's <code>ss</code> output connects to the shifter's <code>ss</code> input. The shared <code>send_data_in</code> signal reaches both blocks.
- The slave-select block's <code>receive_data_out</code> output connects to the shifter's <code>receive_data_in</code> input. The names differ because one block produces the ready flag and the other consumes it.

The APB block has its own port names and connection mapping. Aligning the shifter ports does not by itself verify every top-level instance.

One related point to review in the baud generator: its comments say MOSI changes on the edge opposite the MISO sample edge, but the current MOSI flag conditions use the same CPOL/CPHA edge selection as the MISO sample flags. The shifter follows the flags it receives; it cannot correct that upstream selection.

## 9. Quick meanings

| Name | Think of it as |
|---|---|
| <code>shift_reg</code> | The byte waiting to be sent, one selected bit at a time. |
| <code>temp_reg</code> | The byte being filled from received MISO bits. |
| <code>mosi_out</code> | One outgoing bit at a time. |
| <code>miso_in</code> | One incoming bit at a time. |
| <code>*_sclk*</code> inputs | PCLK timing flags that say “send/save a bit now.” |
| <code>ss = 0</code> | The peripheral is selected. |
| <code>receive_data_in = 1</code> | Show the saved byte on <code>data_miso_out</code>. |

## 10. Plain-language summary

The block loads a whole byte, sends its bits one at a time on MOSI, and saves incoming MISO bits into another byte. MOSI sending and MISO receiving happen together. The baud generator's flags tell it when to work, and <code>ss</code> tells it whether the peripheral is selected.

The shifter's baud-generator and slave-select signal names now line up at their connections. The shifter depends on the edge flags it receives, so the baud generator must produce the intended SPI-edge timing.
