# RTL

Synthesizable design modules are grouped here:

- `apb_slave_interface.v` — APB registers and SPI configuration/data interface
- `Baud_Rate_Generator_block.v` — baud divider and edge timing enables
- `shift_register.v` — MOSI transmit and MISO receive datapath
- `spi_slave_control_select.v` — SPI transfer and slave-select control
- `spi_top.v` — top-level module connecting the blocks

## Integration note

The supplied `spi_top.v` instantiates a module named `baud_rate_generator`, while the existing baud-rate source declares `Baud_Rate_Generator_block`. The module name and port list need to be aligned before building the complete top-level design.

The added files are preserved from the supplied sources. Full integration and compilation have not been validated.
