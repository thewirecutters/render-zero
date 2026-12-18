// tb/tb_full_adder_64.v
`timescale 1ns/1ps

module tb_full_adder_64;
    reg  [5:0] vector;
    wire [1:0] a_trit   = vector[5:4];
    wire [1:0] b_trit   = vector[3:2];
    wire [1:0] cin_trit = vector[1:0];

    wire [1:0] sum_g, cout_g;
    wire [1:0] sum_l, cout_l;
    wire       inv_g, inv_l;
    integer i;
    integer failures;
    integer invalid_count;

    ternary_full_adder_golden golden (
        .a_trit(a_trit), .b_trit(b_trit), .cin_trit(cin_trit),
        .sum_trit(sum_g), .cout_trit(cout_g), .invalid(inv_g)
    );
    ternary_full_adder_lut lut (
        .a_trit(a_trit), .b_trit(b_trit), .cin_trit(cin_trit),
        .sum_trit(sum_l), .cout_trit(cout_l), .invalid(inv_l)
    );

    initial begin
        failures = 0;
        invalid_count = 0;
        for (i = 0; i < 64; i = i + 1) begin
            vector = i[5:0];
            #1;
            if (inv_g) invalid_count = invalid_count + 1;
            if (inv_g !== inv_l) begin
                $display("FAIL: vector %02d invalid mismatch: golden=%b lut=%b", i, inv_g, inv_l);
                failures = failures + 1;
            end else if (!inv_g && ({sum_g, cout_g} !== {sum_l, cout_l})) begin
                $display("FAIL: vector %02d output mismatch: golden=%b lut=%b", i, {sum_g, cout_g}, {sum_l, cout_l});
                failures = failures + 1;
            end
        end
        if (invalid_count !== 37) begin
            $display("FAIL: expected 37 invalid vectors, got %0d", invalid_count);
            failures = failures + 1;
        end
        if (failures == 0)
            $display("PASS: 64/64 vectors verified");
        else
            $display("FAIL: %0d mismatches", failures);
        $finish(failures != 0);
    end
endmodule
