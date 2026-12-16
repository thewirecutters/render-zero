"""Canonical 24-Trit Balanced-Ternary RBNS ALU & Dual-Rail Encoding Engine."""
from typing import List, Tuple

TRIT_WIDTH = 24
TRYTE_WIDTH = 6
MAX_TRIT_INT = (3 ** TRIT_WIDTH - 1) // 2  # +/- 141,214,768,240,793

# Canonical Dual-Rail (P, N) 2-bit encoding:
#   +1 -> 0b10 (P=1, N=0)
#    0 -> 0b00 (P=0, N=0)
#   -1 -> 0b01 (P=0, N=1)
# TRAP -> 0b11 (P=1, N=1)
DUAL_RAIL_ENC = {1: 0b10, 0: 0b00, -1: 0b01}
DUAL_RAIL_DEC = {0b10: 1, 0b00: 0, 0b01: -1}


def encode_trit(t: int) -> int:
    if t not in DUAL_RAIL_ENC:
        raise ValueError(f"Invalid balanced trit: {t}")
    return DUAL_RAIL_ENC[t]


def decode_trit(bits: int) -> int:
    masked = bits & 0b11
    if masked == 0b11:
        raise RuntimeError("TRAP_PATTERN: Forbidden Dual-Rail (1,1) state detected")
    return DUAL_RAIL_DEC[masked]


def pack_trits(trits: List[int]) -> int:
    """Pack up to 4 balanced trits into a single 8-bit unsigned byte (LSD in bits [1:0])."""
    if len(trits) > 4:
        raise ValueError("pack_trits accepts at most 4 trits per byte")
    byte_val = 0
    for i, t in enumerate(trits):
        byte_val |= encode_trit(t) << (2 * i)
    return byte_val


def unpack_trits(byte_val: int, count: int = 4) -> List[int]:
    """Unpack `count` balanced trits (up to 4) from an 8-bit byte."""
    return [decode_trit((byte_val >> (2 * i)) & 0b11) for i in range(count)]


def t_not(a: int) -> int:
    return -a


def t_and(a: int, b: int) -> int:
    return min(a, b)


def t_or(a: int, b: int) -> int:
    return max(a, b)


def t_mul(a: int, b: int) -> int:
    return a * b


def t_xor(a: int, b: int) -> int:
    s = a + b
    return -1 if s == 2 else (1 if s == -2 else s)


FULL_ADDER_TABLE = {
    -3: (0, -1),
    -2: (1, -1),
    -1: (-1, 0),
    0: (0, 0),
    1: (1, 0),
    2: (-1, 1),
    3: (0, 1),
}


def t_full_add(a: int, b: int, c_in: int = 0) -> Tuple[int, int]:
    """Exhaustive 27-state balanced-ternary full adder returning (sum_trit, carry_out)."""
    return FULL_ADDER_TABLE[a + b + c_in]


def from_int(val: int, width: int = TRIT_WIDTH) -> List[int]:
    """Encode signed integer into LSD-first balanced-ternary vector of length `width`."""
    limit = (3 ** width - 1) // 2
    if abs(val) > limit:
        raise OverflowError(f"Integer {val} exceeds {width}-trit range +/-{limit}")
    trits: List[int] = []
    n = val
    for _ in range(width):
        rem = n % 3
        n //= 3
        if rem == 2:
            rem = -1
            n += 1
        trits.append(rem)
    return trits


def to_int(trits: List[int]) -> int:
    """Decode LSD-first balanced-ternary vector into base-10 integer."""
    return sum(t * (3 ** i) for i, t in enumerate(trits))


def rbns_negate(trits: List[int]) -> List[int]:
    """O(1) hardware dual-rail wire swap negation."""
    return [-t for t in trits]


def rbns_add(a_trits: List[int], b_trits: List[int]) -> Tuple[List[int], int]:
    """Multi-trit balanced-ternary addition returning (sum_vector, carry_out)."""
    width = len(a_trits)
    out = [0] * width
    carry = 0
    for i in range(width):
        out[i], carry = t_full_add(a_trits[i], b_trits[i], carry)
    return out, carry


def rbns_sub(a_trits: List[int], b_trits: List[int]) -> Tuple[List[int], int]:
    """Subtraction via zero-cost negation + RBNS addition."""
    return rbns_add(a_trits, rbns_negate(b_trits))


def rbns_mul(a_trits: List[int], b_trits: List[int], width: int = TRIT_WIDTH) -> List[int]:
    """Balanced-ternary multiplication checked against `width`-trit symmetric range."""
    prod = to_int(a_trits) * to_int(b_trits)
    return from_int(prod, width=width)


def rbns_div(a_trits: List[int], b_trits: List[int], width: int = TRIT_WIDTH) -> List[int]:
    denom = to_int(b_trits)
    if denom == 0:
        raise ZeroDivisionError("Ternary division by zero")
    quot = int(to_int(a_trits) / denom)
    return from_int(quot, width=width)
