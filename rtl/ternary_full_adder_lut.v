// rtl/ternary_full_adder_lut.v
// Canonical dual-rail balanced-ternary full-adder LUT.
// Encoding: positive one is 2'b10, zero is 2'b00, negative one is 2'b01, invalid is 2'b11.
`timescale 1ns/1ps
`default_nettype none

module ternary_full_adder_lut (
    input  wire [1:0] a_trit,
    input  wire [1:0] b_trit,
    input  wire [1:0] cin_trit,
    output wire [1:0] sum_trit,
    output wire [1:0] cout_trit,
    output wire       invalid
);
    wire a_pos  = a_trit[1];
    wire a_neg  = a_trit[0];
    wire b_pos  = b_trit[1];
    wire b_neg  = b_trit[0];
    wire cin_pos = cin_trit[1];
    wire cin_neg = cin_trit[0];

    // {cout_trit, sum_trit}; the default is intentionally X for all 37 invalid vectors.
    reg [3:0] fa_lut;
    always @(*) begin
        case ({a_trit, b_trit, cin_trit})
            6'b00_00_00: fa_lut = 4'b0000;
            6'b00_00_01: fa_lut = 4'b0001;
            6'b00_00_10: fa_lut = 4'b0010;
            6'b00_01_00: fa_lut = 4'b0001;
            6'b00_01_01: fa_lut = 4'b0110;
            6'b00_01_10: fa_lut = 4'b0000;
            6'b00_10_00: fa_lut = 4'b0010;
            6'b00_10_01: fa_lut = 4'b0000;
            6'b00_10_10: fa_lut = 4'b1001;

            6'b01_00_00: fa_lut = 4'b0001;
            6'b01_00_01: fa_lut = 4'b0110;
            6'b01_00_10: fa_lut = 4'b0000;
            6'b01_01_00: fa_lut = 4'b0110;
            6'b01_01_01: fa_lut = 4'b0100;
            6'b01_01_10: fa_lut = 4'b0001;
            6'b01_10_00: fa_lut = 4'b0000;
            6'b01_10_01: fa_lut = 4'b0001;
            6'b01_10_10: fa_lut = 4'b0010;

            6'b10_00_00: fa_lut = 4'b0010;
            6'b10_00_01: fa_lut = 4'b0000;
            6'b10_00_10: fa_lut = 4'b1001;
            6'b10_01_00: fa_lut = 4'b0000;
            6'b10_01_01: fa_lut = 4'b0001;
            6'b10_01_10: fa_lut = 4'b0010;
            6'b10_10_00: fa_lut = 4'b1001;
            6'b10_10_01: fa_lut = 4'b0010;
            6'b10_10_10: fa_lut = 4'b1000;

            default: fa_lut = 4'bxxxx;
        endcase
    end

    assign {cout_trit, sum_trit} = fa_lut;
    assign invalid = (a_pos & a_neg) | (b_pos & b_neg) | (cin_pos & cin_neg);
endmodule
`default_nettype wire
