# `render-zero`

Deterministic 24-trit balanced-ternary Redundant Balanced Number System (RBNS) ALU, 4-stage pipelined Clifford Algebra $G(3,0,0)$ FPGA co-processor, out-of-band ATtiny85 hardware safety watchdog, and end-to-end `Tern`-to-M0 compiler & virtual machine.

## Architecture Highlights
- **Dual-Rail Balanced-Ternary RTL (`rtl/`):** 24-trit (48-bit dual-rail) carry-save ALU with zero-gate-delay wire-swap negation and real-time forbidden `(1,1)` fault trapping (`TRAP_PATTERN`).
- **Clifford $G(3,0,0)$ Co-Processor (`rtl/ga_multiply.v`):** 4-stage pipelined 8-blade geometric product accelerator driven by the exact 64-bit Cayley sign mask (`64'hCCCC_6666_AAAA_0000`).
- **Out-of-Band Safety Supervisor (`hardware/attiny85_watchdog.c`):** Independent ATtiny85 MCU enforcing $1.2\text{ V} \pm 5\%$ core voltage monitoring, $>85^\circ\text{C}$ thermal cutoff, and $500\text{ ms}$ heartbeat supervision with $<1\text{ }\mu\text{s}$ physical LDO disable.
- **4-Stage `Tern` Compiler & M0 VM (`compiler/`, `vm/`):** EBNF parser, DAG state graph, A* energy-weighted scheduler, and 27-register M0 virtual machine verified exhaustively across all 27 full-adder states.

## Quickstart Verification
```bash
pip install pytest
PYTHONPATH=. pytest -v
iverilog -g2005 -o sim_build.vvp rtl/*.v sim/tb_top.v && vvp sim_build.vvp
python3 scripts/quarantine_check.py
```
