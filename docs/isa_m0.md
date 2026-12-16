# Canonical M0 Instruction Set Architecture (ISA)

- **Word Width:** 24 Trits (48 Physical Dual-Rail Bits = 6 Bytes; symmetric range +/- 141,214,768,240,793)
- **Register File:** 27 General-Purpose Registers (`R0` hardwired zero, `R1`–`R24` operands, `R25` FP, `R26` SP)
- **Dual-Rail Trit Encoding:** `+1 = 2'b10`, `0 = 2'b00`, `-1 = 2'b01`, `2'b11 = TRAP_PATTERN`

| Opcode | Mnemonic | Semantics | Cycles |
| :---: | :--- | :--- | :---: |
| `0x00` | `NOP` | No operation | 1 |
| `0x01` | `MOV` | `Rd <- Rs` | 1 |
| `0x02` | `ADD` | `Rd <- rbns_add(Rs1, Rs2)` | 1 |
| `0x03` | `SUB` | `Rd <- rbns_add(Rs1, NEG(Rs2))` | 1 |
| `0x04` | `MUL` | `Rd <- rbns_mul(Rs1, Rs2)` | 3 |
| `0x05` | `AND` | `Rd[i] <- min(Rs1[i], Rs2[i])` | 1 |
| `0x06` | `OR` | `Rd[i] <- max(Rs1[i], Rs2[i])` | 1 |
| `0x07` | `XOR` | `Rd[i] <- (Rs1[i] + Rs2[i]) mod 3` | 1 |
| `0x08` | `NEG` | `Rd <- -Rs` (zero-gate wire swap) | 1 |
| `0x0C` | `LOAD` | `Rd <- Imm24 / MEM[Addr]` | 2 |
| `0x0D` | `STORE` | `MEM[Addr] <- Rs` | 2 |
| `0x0E` | `CMP3` | `Rd <- sgn(Rs1 - Rs2) in {-1,0,+1}` | 1 |
| `0x0F` | `HALT` | Halt VM execution | 1 |
