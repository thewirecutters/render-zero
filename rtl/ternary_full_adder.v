// rtl/ternary_full_adder.v
// Canonical Dual-Rail (P, N) Balanced-Ternary Full Adder with Hardware Fault Trap
`default_nettype none

module ternary_full_adder (
    input  wire [1:0] a_trit,      // [1]=P, [0]=N: 10->+1, 00->0, 01->-1, 11->TRAP
    input  wire [1:0] b_trit,
    input  wire [1:0] cin_trit,
    output reg  [1:0] sum_trit,
    output reg  [1:0] cout_trit,
    output wire       trap_fault
);

    assign trap_fault = (a_trit == 2'b11) | (b_trit == 2'b11) | (cin_trit == 2'b11);

    wire signed [2:0] a_val   = (a_trit   == 2'b10) ?  3'sd1 : ((a_trit   == 2'b01) ? -3'sd1 : 3'sd0);
    wire signed [2:0] b_val   = (b_trit   == 2'b10) ?  3'sd1 : ((b_trit   == 2'b01) ? -3'sd1 : 3'sd0);
    wire signed [2:0] cin_val = (cin_trit == 2'b10) ?  3'sd1 : ((cin_trit == 2'b01) ? -3'sd1 : 3'sd0);

    wire signed [2:0] total = a_val + b_val + cin_val;

    always @(*) begin
        if (trap_fault) begin
            sum_trit  = 2'b11;
            cout_trit = 2'b11;
        end else begin
            case (total)
                -3'sd3: begin sum_trit = 2'b00; cout_trit = 2'b01; end
                -3'sd2: begin sum_trit = 2'b10; cout_trit = 2'b01; end
                -3'sd1: begin sum_trit = 2'b01; cout_trit = 2'b00; end
                 3'sd0: begin sum_trit = 2'b00; cout_trit = 2'b00; end
                 3'sd1: begin sum_trit = 2'b10; cout_trit = 2'b00; end
                 3'sd2: begin sum_trit = 2'b01; cout_trit = 2'b10; end
                 3'sd3: begin sum_trit = 2'b00; cout_trit = 2'b10; end
                default: begin sum_trit = 2'b00; cout_trit = 2'b00; end
            endcase
        end
    end

endmodule
`default_nettype wire
