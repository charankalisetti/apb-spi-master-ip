# APB Interfaced SPI Master IP Core

A learning project for an APB3-programmable SPI master peripheral.

## Current status

Initial RTL modules and matching simulation testbenches are organized under `rtl/` and `tb/`. These files were added from the supplied local sources. Full integration and simulation validation are still pending.

## Architecture

![APB SPI Master top-level architecture](docs/01_architecture/top_level_architecture.svg)

- [Phase 1 reference sheet](docs/01_architecture/phase_1_top_level_architecture.md)
- [Editable draw.io diagram](docs/01_architecture/top_level_architecture.drawio)
- [SVG diagram export](docs/01_architecture/top_level_architecture.svg)
- [Baud-rate generator beginner guide](docs/04_baud_generator/baud_generator_beginner_guide.md)
- [RTL file index](rtl/README.md)
- [Testbench file index](tb/README.md)

## Proposed baseline

- APB3 programming interface with 32-bit address/data defaults
- One synchronous `PCLK` domain with active-low `PRESETn`
- 8-bit SPI transfers supporting modes 0–3
- Parameterized active-low chip-select outputs
- Clock-divider timing enables generated from `PCLK`
- No FIFO or DMA in the initial architecture

The register map, divider behavior, and optional interrupt behavior should be reviewed against the RTL as it develops.

## Repository layout

```text
apb-spi-master-ip/
├── docs/
│   ├── 01_architecture/       # Top-level diagrams and interface reference sheets
│   ├── 02_fsm_flowcharts/     # Controller flowcharts
│   ├── 03_learning_notes/     # Protocol notes and calculations
│   └── 04_baud_generator/     # Baud-rate generator guide and diagrams
├── rtl/                       # Synthesizable RTL modules
├── tb/                        # Matching simulation testbenches
├── scripts/                   # Build and automation scripts
└── README.md
```
