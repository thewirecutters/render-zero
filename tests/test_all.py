"""Exhaustive Verification Suite for Gates G-01 (RBNS), G-02 (Compiler/VM), and G-03 (Clifford G3)."""
import pytest
from vm.rbns_alu import (
    TRIT_WIDTH,
    MAX_TRIT_INT,
    decode_trit,
    pack_trits,
    unpack_trits,
    t_full_add,
    from_int,
    to_int,
    rbns_add,
    rbns_sub,
    rbns_negate,
)
from vm.clifford_sim import (
    blade_product_sign_and_index,
    embed_trits,
    extract_trits,
    rotor_negate_e1,
)
from compiler.pipeline_and_vm import (
    parse_source,
    build_state_graph,
    astar_optimize,
    generate_m0_code,
    M0VirtualMachine,
)


def test_gate_g01_full_adder_all_27_states():
    """Verify all 3^3 = 27 input permutations of t_full_add."""
    count = 0
    for a in (-1, 0, 1):
        for b in (-1, 0, 1):
            for cin in (-1, 0, 1):
                s, cout = t_full_add(a, b, cin)
                assert s in (-1, 0, 1)
                assert cout in (-1, 0, 1)
                assert 3 * cout + s == a + b + cin
                count += 1
    assert count == 27


def test_gate_g01_dual_rail_trap_and_packing():
    """Verify 4-trit-per-byte packing and hardware trap on forbidden (1,1) state."""
    sample = [-1, 0, 1, -1]
    packed = pack_trits(sample)
    assert unpack_trits(packed, 4) == sample

    with pytest.raises(RuntimeError, match="TRAP_PATTERN"):
        decode_trit(0b11)


def test_gate_g01_24trit_round_trip_and_arithmetic():
    """Verify from_int/to_int across full 24-trit range (+/- 141,214,768,240,793)."""
    test_values = [
        0, 1, -1, 151, -151, 65537, -65537, 9896087,
        7174453, -7174453, MAX_TRIT_INT, -MAX_TRIT_INT,
    ]
    for v in test_values:
        encoded = from_int(v)
        assert len(encoded) == TRIT_WIDTH
        assert to_int(encoded) == v
        assert to_int(rbns_negate(encoded)) == -v

    a_t, b_t = from_int(65537), from_int(151)
    sum_t, c_add = rbns_add(a_t, b_t)
    diff_t, c_sub = rbns_sub(a_t, b_t)
    assert c_add == 0 and to_int(sum_t) == 65688
    assert c_sub == 0 and to_int(diff_t) == 65386


def test_gate_g02_tern_compiler_pipeline_and_m0_vm():
    """Verify end-to-end compilation and execution of 151 * 65537 == 9,896,087."""
    source = """
    field verify_m0 {
        input: x = 151
        input: y = 65537
        constraints: { x > 0 }
        target: z = x * y
    }
    """
    ast = parse_source(source)
    graph = build_state_graph(ast)
    schedule = astar_optimize(graph)
    m0_code = generate_m0_code(graph, schedule, store_addr=100)

    vm = M0VirtualMachine()
    vm.execute(m0_code)

    assert vm.read_memory_int(100) == 9896087
    assert vm.cycles == 10
    assert vm.energy_pj == pytest.approx(11.4)


def test_gate_g02_astar_zero_cost_negation_rewrite():
    """Verify A* optimizer rewrites `a - b` into NEG + ADD using wire-swap negation."""
    source = """
    field sub_opt {
        input: a = 1000
        input: b = 350
        target: d = a - b
    }
    """
    ast = parse_source(source)
    graph = build_state_graph(ast)
    schedule = astar_optimize(graph)
    assert schedule[0][0] == "NEG_ADD"

    m0_code = generate_m0_code(graph, schedule, store_addr=42)
    vm = M0VirtualMachine()
    vm.execute(m0_code)
    assert vm.read_memory_int(42) == 650


def test_gate_g03_clifford_g3_cayley_and_rotor_negation():
    """Verify G(3,0,0) Cayley sign parity and 180-degree rotor ternary NOT."""
    # Verify e1 * e2 = +e12 and e2 * e1 = -e12
    assert blade_product_sign_and_index(1, 2) == (1, 3)
    assert blade_product_sign_and_index(2, 1) == (-1, 3)
    # Verify e12 * e12 = -1
    assert blade_product_sign_and_index(3, 3) == (-1, 0)

    for t in (-1, 0, 1):
        mv = embed_trits([t])
        rotated = rotor_negate_e1(mv)
        extracted = extract_trits(rotated, count=1)[0]
        assert extracted == -t
