# Clifford Algebra G(3,0,0) Co-Processor Specification

- **Basis Indexing (3-bit bitmask):** `0: 1`, `1: e1`, `2: e2`, `3: e12`, `4: e3`, `5: e13`, `6: e23`, `7: e123`
- **Target Blade Rule:** `target_blade = a ^ b`
- **64-Bit Cayley Sign Mask (`bit[(a<<3)|b] == 1` iff sign is `-1`):** `64'hCCCC_6666_AAAA_0000`
- **Rotor Ternary Negation:** Sandwiching `v = t * e1` with `R = -e12` yields `R v R^dagger = -t * e1`.
