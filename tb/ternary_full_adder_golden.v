// tb/ternary_full_adder_golden.v
// Behavioral reference for the canonical ternary full-adder LUT.
`timescale 1ns/1ps
`default_nettype none

module ternary_full_adder_golden (
    input  wire [1:0] a_trit,
    input  wire [1:0] b_trit,
    input  wire [1:0] cin_trit,
    output reg  [1:0] sum_trit,
    output reg  [1:0] cout_trit,
    output wire       invalid
);
    assign invalid = (a_trit[1] & a_trit[0]) |
                     (b_trit[1] & b_trit[0]) |
                     (cin_trit[1] & cin_trit[0]);

    reg [3:0] golden;
    always @(*) begin
        if (invalid) begin
            // All 37 vectors containing at least one (1,1) rail pair are invalid.
            golden = 4'b0000;
        end else begin
            case ({a_trit, b_trit, cin_trit})
                6'b00_00_00: golden = 4'b0000;
                6'b00_00_01: golden = 4'b0001;
                6'b00_00_10: golden = 4'b0010;
                6'b00_01_00: golden = 4'b0001;
                6'b00_01_01: golden = 4'b0110;
                6'b00_01_10: golden = 4'b0000;
                6'b00_10_00: golden = 4'b0010;
                6'b00_10_01: golden = 4'b0000;
                6'b00_10_10: golden = 4'b1001;
                6'b01_00_00: golden = 4'b0001;
                6'b01_00_01: golden = 4'b0110;
                6'b01_00_10: golden = 4'b0000;
                6'b01_01_00: golden = 4'b0110;
                6'b01_01_01: golden = 4'b0100;
                6'b01_01_10: golden = 4'b0001;
                6'b01_10_00: golden = 4'b0000;
                6'b01_10_01: golden = 4'b0001;
                6'b01_10_10: golden = 4'b0010;
                6'b10_00_00: golden = 4'b0010;
                6'b10_00_01: golden = 4'b0000;
                6'b10_00_10: golden = 4'b1001;
                6'b10_01_00: golden = 4'b0000;
                6'b10_01_01: golden = 4'b0001;
                6'b10_01_10: golden = 4'b0010;
                6'b10_10_00: golden = 4'b1001;
                6'b10_10_01: golden = 4'b0010;
                6'b10_10_10: golden = 4'b1000;
                default:      golden = 4'b0000;
            endcase
        end
        {cout_trit, sum_trit} = golden;
    end
endmodule
`default_nettype wire
