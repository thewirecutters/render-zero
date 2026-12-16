"""Clifford Algebra G(3,0,0) 8-Blade Geometric Co-Processor Reference Simulator."""
from typing import List, Tuple

BLADE_NAMES = ["1", "e1", "e2", "e12", "e3", "e13", "e23", "e123"]
CAYLEY_SIGN_MASK = 0xCCCC6666AAAA0000  # Exact 64-bit G(3,0,0) sign mask


def blade_product_sign_and_index(a: int, b: int) -> Tuple[int, int]:
    """Return (sign, target_blade_idx) for basis blades E_a * E_b in G(3,0,0)."""
    bit_pos = (a << 3) | b
    sign = -1 if ((CAYLEY_SIGN_MASK >> bit_pos) & 1) else 1
    return sign, a ^ b


def geometric_product(mv_a: List[float], mv_b: List[float]) -> List[float]:
    """Compute the 8-D multivector geometric product A * B in G(3,0,0)."""
    if len(mv_a) != 8 or len(mv_b) != 8:
        raise ValueError("G(3,0,0) multivectors must have 8 components")
    res = [0.0] * 8
    for a in range(8):
        if mv_a[a] == 0.0:
            continue
        for b in range(8):
            if mv_b[b] == 0.0:
                continue
            sign, target_idx = blade_product_sign_and_index(a, b)
            res[target_idx] += sign * mv_a[a] * mv_b[b]
    return res


def _quantize_trit(val: float, threshold: float = 0.33) -> int:
    if val > threshold:
        return 1
    if val < -threshold:
        return -1
    return 0


def embed_trits(trits: List[int]) -> List[float]:
    """Embed up to 8 balanced trits into an 8-blade G(3,0,0) multivector."""
    mv = [0.0] * 8
    if len(trits) == 1:
        mv[1] = float(trits[0])
    else:
        for i, t in enumerate(trits[:8]):
            mv[i] = float(t)
    return mv


def extract_trits(mv: List[float], count: int = 8) -> List[int]:
    """Quantize and extract balanced trits from a G(3,0,0) multivector."""
    if count == 1:
        return [_quantize_trit(mv[1])]
    return [_quantize_trit(mv[i]) for i in range(min(count, 8))]


def rotor_negate_e1(mv: List[float]) -> List[float]:
    """Apply 180-degree xy-plane rotor R = -e12: v' = R * v * R_rev."""
    r = [0.0, 0.0, 0.0, -1.0, 0.0, 0.0, 0.0, 0.0]
    r_rev = [0.0, 0.0, 0.0, 1.0, 0.0, 0.0, 0.0, 0.0]
    return geometric_product(geometric_product(r, mv), r_rev)
