// rtl/ternary_full_adder.v
// Canonical dual-rail balanced-ternary full-adder wrapper with hardware fault trap.
`default_nettype none

module ternary_full_adder (
    input  wire [1:0] a_trit,      // [1]=P, [0]=N: 10->+1, 00->0, 01->-1, 11->TRAP
    input  wire [1:0] b_trit,
    input  wire [1:0] cin_trit,
    output wire [1:0] sum_trit,
    output wire [1:0] cout_trit,
    output wire       trap_fault
);
    ternary_full_adder_lut u_lut (
        .a_trit   (a_trit),
        .b_trit   (b_trit),
        .cin_trit (cin_trit),
        .sum_trit (sum_trit),
        .cout_trit(cout_trit),
        .invalid  (trap_fault)
    );
endmodule
`default_nettype wire
