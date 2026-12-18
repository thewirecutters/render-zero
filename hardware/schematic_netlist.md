# Inter-Chip Netlist & ATtiny85 Safety Supervisor Wiring

| Net Name | Source | Destination | Electrical Constraint |
| :--- | :--- | :--- | :--- |
| `WDOG_HB_SDA` | FPGA Pin 25 (`IOB10A`) | ATtiny85 Pin 5 (`PB0`) | 3.3V CMOS, 4.7k pull-up; 200 ms toggle (<500 ms trip) |
| `VCORE_1V2_SENSE` | FPGA 1.2V Core Rail | ATtiny85 Pin 2 (`PB3/ADC3`) | Kelvin sense + 100 nF cap; trips outside 1.14V–1.26V |
| `NTC_TEMP_SENSE` | 10k NTC (`B=3950K`) | ATtiny85 Pin 3 (`PB4/ADC2`) | 10k 0.1% divider to 3.3V_AUX; trips >85 C |
| `LDO_KILL_EN_N` | ATtiny85 Pin 6 (`PB1`) | 1.2V Core LDO `EN` | Active-LOW LDO-kill request; cutoff timing requires an external comparator and board-level measurement; 10k pull-down |
| `MRAM_SPI_BUS[3:0]` | FPGA / SKY130 SPI Master | Everspin `MR25H10CDFR` | 40 MHz SPI Mode 0, 50 Ohm single-ended traces |
