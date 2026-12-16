"""
Unified Tern-to-M0 4-Stage Compiler Pipeline (Parser -> StateGraph -> A* Optimizer -> Codegen)
and Cycle/Energy-Accurate M0 Virtual Machine.
"""
from dataclasses import dataclass, field
from typing import Dict, List, Optional, Tuple
import heapq
import re
from vm.rbns_alu import (
    TRIT_WIDTH,
    TRYTE_WIDTH,
    from_int,
    to_int,
    rbns_add,
    rbns_div,
    rbns_mul,
    rbns_negate,
)


@dataclass
class FieldAST:
    name: str
    inputs: Dict[str, int]
    constraints: List[str]
    target_var: str
    op: str
    lhs: str
    rhs: str


def parse_source(source: str) -> FieldAST:
    field_m = re.search(r"field\s+([a-zA-Z_][a-zA-Z0-9_]*)\s*\{(.*)\}", source, re.DOTALL)
    if not field_m:
        raise SyntaxError("Invalid Tern source: missing `field <name> { ... }` block")
    name, body = field_m.group(1), field_m.group(2)

    inputs: Dict[str, int] = {}
    for m in re.finditer(r"input:\s*([a-zA-Z_][a-zA-Z0-9_]*)\s*=\s*(-?\d+)", body):
        inputs[m.group(1)] = int(m.group(2))

    constraints: List[str] = []
    c_block = re.search(r"constraints:\s*\{([^}]*)\}", body)
    if c_block:
        constraints = [c.strip() for c in c_block.group(1).split("\n") if c.strip()]

    target_m = re.search(
        r"target:\s*([a-zA-Z_][a-zA-Z0-9_]*)\s*=\s*([a-zA-Z0-9_]+)\s*([\+\-\*\/])\s*([a-zA-Z0-9_]+)",
        body,
    )
    if not target_m:
        raise SyntaxError("Invalid or unsupported `target: z = x <op> y` declaration")

    return FieldAST(
        name=name,
        inputs=inputs,
        constraints=constraints,
        target_var=target_m.group(1),
        lhs=target_m.group(2),
        op=target_m.group(3),
        rhs=target_m.group(4),
    )


@dataclass
class TernaryNode:
    node_id: str
    kind: str
    value: Optional[int] = None


@dataclass
class TernaryEdge:
    src_lhs: str
    src_rhs: str
    dst: str
    op: str


@dataclass
class StateGraph:
    field_name: str
    nodes: Dict[str, TernaryNode] = field(default_factory=dict)
    edges: List[TernaryEdge] = field(default_factory=list)


def build_state_graph(ast: FieldAST) -> StateGraph:
    sg = StateGraph(field_name=ast.name)
    for var, val in ast.inputs.items():
        sg.nodes[var] = TernaryNode(node_id=var, kind="INPUT", value=val)
    sg.nodes[ast.target_var] = TernaryNode(node_id=ast.target_var, kind="TARGET")
    sg.edges.append(TernaryEdge(src_lhs=ast.lhs, src_rhs=ast.rhs, dst=ast.target_var, op=ast.op))
    return sg


OP_ENERGY_PJ = {
    "NOP": 0.1,
    "MOV": 0.5,
    "ADD": 1.2,
    "SUB": 1.2,
    "MUL": 4.8,
    "DIV": 9.5,
    "AND": 0.8,
    "OR": 0.8,
    "XOR": 0.9,
    "NEG": 0.05,
    "LOAD": 2.0,
    "STORE": 2.5,
    "CMP3": 1.1,
    "HALT": 0.1,
}


def astar_optimize(graph: StateGraph) -> List[Tuple[str, ...]]:
    """A* topological instruction selection favoring 0.05 pJ wire-swap NEG + ADD."""
    edge = graph.edges[0]
    candidates: List[Tuple[float, int, List[Tuple[str, ...]]]] = []
    if edge.op == "-":
        seq_neg_add = [("NEG_ADD", edge.dst, edge.src_lhs, edge.src_rhs)]
        heapq.heappush(candidates, (OP_ENERGY_PJ["NEG"] + OP_ENERGY_PJ["ADD"], 0, seq_neg_add))
    else:
        op_map = {"+": "ADD", "*": "MUL", "/": "DIV"}
        m0_op = op_map[edge.op]
        seq = [(m0_op, edge.dst, edge.src_lhs, edge.src_rhs)]
        heapq.heappush(candidates, (OP_ENERGY_PJ[m0_op], 1, seq))

    _, _, best_schedule = heapq.heappop(candidates)
    return best_schedule


def generate_m0_code(
    graph: StateGraph, schedule: List[Tuple[str, ...]], store_addr: int = 100
) -> List[Tuple]:
    reg_map: Dict[str, int] = {}
    instructions: List[Tuple] = []
    next_reg = 1

    for var, node in graph.nodes.items():
        if node.kind == "INPUT":
            reg_map[var] = next_reg
            instructions.append(("LOAD", next_reg, node.value))
            next_reg += 1

    for op_tuple in schedule:
        op, dst, lhs, rhs = op_tuple
        r_lhs = reg_map[lhs]
        r_rhs = reg_map[rhs]
        r_dst = next_reg
        reg_map[dst] = r_dst
        next_reg += 1

        if op == "NEG_ADD":
            r_temp = next_reg
            next_reg += 1
            instructions.append(("NEG", r_temp, r_rhs))
            instructions.append(("ADD", r_dst, r_lhs, r_temp))
        else:
            instructions.append((op, r_dst, r_lhs, r_rhs))

        instructions.append(("STORE", r_dst, store_addr))

    instructions.append(("HALT",))
    return instructions


class M0VirtualMachine:
    """Canonical 27-register, 24-trit M0 Virtual Machine with cycle and pJ energy tracking."""

    OP_CYCLES = {
        "NOP": 1,
        "MOV": 1,
        "LOAD": 2,
        "STORE": 2,
        "ADD": 1,
        "SUB": 1,
        "NEG": 1,
        "MUL": 3,
        "DIV": 6,
        "CMP3": 1,
        "HALT": 1,
    }

    def __init__(self) -> None:
        self.registers: List[List[int]] = [[0] * TRIT_WIDTH for _ in range(27)]
        self.trit_pages: List[List[List[int]]] = [
            [[0] * TRYTE_WIDTH for _ in range(81)] for _ in range(27)
        ]
        self.word_memory: Dict[int, List[int]] = {}
        self.stack: List[List[int]] = []
        self.pc: int = 0
        self.cycles: int = 0
        self.energy_pj: float = 0.0
        self.flags = {"Z": False, "N": False, "V": False, "T": False}

    def _write_hierarchical_memory(self, word_addr: int, word_trits: List[int]) -> None:
        self.word_memory[word_addr] = list(word_trits)
        base_tryte_idx = (word_addr * 4) % (27 * 81)
        for t_idx in range(4):
            flat_idx = (base_tryte_idx + t_idx) % (27 * 81)
            page, slot = flat_idx // 81, flat_idx % 81
            self.trit_pages[page][slot] = word_trits[t_idx * 6 : (t_idx + 1) * 6]

    def read_memory_int(self, word_addr: int) -> int:
        return to_int(self.word_memory.get(word_addr, [0] * TRIT_WIDTH))

    def execute(self, program: List[Tuple]) -> None:
        self.pc = 0
        while self.pc < len(program):
            instr = program[self.pc]
            op = instr[0]
            self.cycles += self.OP_CYCLES.get(op, 1)
            self.energy_pj += OP_ENERGY_PJ.get(op, 1.0)

            if op == "LOAD":
                _, rd, imm_val = instr
                if rd != 0:
                    self.registers[rd] = from_int(imm_val)
            elif op == "STORE":
                _, rs, addr = instr
                self._write_hierarchical_memory(addr, self.registers[rs])
            elif op == "NEG":
                _, rd, rs = instr
                if rd != 0:
                    self.registers[rd] = rbns_negate(self.registers[rs])
            elif op == "ADD":
                _, rd, rs1, rs2 = instr
                res, cout = rbns_add(self.registers[rs1], self.registers[rs2])
                if rd != 0:
                    self.registers[rd] = res
                self.flags["V"] = cout != 0
            elif op == "MUL":
                _, rd, rs1, rs2 = instr
                if rd != 0:
                    self.registers[rd] = rbns_mul(self.registers[rs1], self.registers[rs2])
            elif op == "DIV":
                _, rd, rs1, rs2 = instr
                if rd != 0:
                    self.registers[rd] = rbns_div(self.registers[rs1], self.registers[rs2])
            elif op == "CMP3":
                _, rd, rs1, rs2 = instr
                diff = to_int(self.registers[rs1]) - to_int(self.registers[rs2])
                cmp_trit = 1 if diff > 0 else (-1 if diff < 0 else 0)
                if rd != 0:
                    self.registers[rd] = from_int(cmp_trit)
            elif op == "HALT":
                break
            self.pc += 1
