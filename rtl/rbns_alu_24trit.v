// rtl/rbns_alu_24trit.v
// 24-Trit (48-Bit Physical Dual-Rail) Balanced-Ternary RBNS ALU for M0 Architecture
`default_nettype none

module rbns_alu_24trit (
    input  wire [7:0]  opcode,
    input  wire [47:0] op_a,
    input  wire [47:0] op_b,
    output reg  [47:0] result,
    output wire        flag_zero,
    output wire        flag_neg,
    output reg         flag_ovf,
    output wire        flag_trap
);

    wire [47:0] op_b_neg;
    genvar i;
    generate
        for (i = 0; i < 24; i = i + 1) begin : gen_neg_b
            assign op_b_neg[2*i + 1] = op_b[2*i];
            assign op_b_neg[2*i]     = op_b[2*i + 1];
        end
    endgenerate

    wire is_sub = (opcode == 8'h03) || (opcode == 8'h0E);
    wire [47:0] adder_b = is_sub ? op_b_neg : op_b;

    wire [47:0] stage1_sum;
    wire [47:0] stage1_cout;
    wire [23:0] trap_stage1;

    wire [47:0] final_sum;
    wire [47:0] final_cout;
    wire [23:0] trap_stage2;

    generate
        for (i = 0; i < 24; i = i + 1) begin : gen_rbns_stages
            ternary_full_adder u_tfa_s1 (
                .a_trit    (op_a[2*i + 1 : 2*i]),
                .b_trit    (adder_b[2*i + 1 : 2*i]),
                .cin_trit  (2'b00),
                .sum_trit  (stage1_sum[2*i + 1 : 2*i]),
                .cout_trit (stage1_cout[2*i + 1 : 2*i]),
                .trap_fault(trap_stage1[i])
            );

            wire [1:0] prev_carry;
            if (i == 0) begin : gen_c0
                assign prev_carry = 2'b00;
            end else begin : gen_ci
                assign prev_carry = stage1_cout[2*(i-1) + 1 : 2*(i-1)];
            end

            ternary_full_adder u_tfa_s2 (
                .a_trit    (stage1_sum[2*i + 1 : 2*i]),
                .b_trit    (prev_carry),
                .cin_trit  (2'b00),
                .sum_trit  (final_sum[2*i + 1 : 2*i]),
                .cout_trit (final_cout[2*i + 1 : 2*i]),
                .trap_fault(trap_stage2[i])
            );
        end
    endgenerate

    wire [47:0] and_res, or_res, xor_res, neg_a_res;
    generate
        for (i = 0; i < 24; i = i + 1) begin : gen_logic_ops
            wire [1:0] ta = op_a[2*i + 1 : 2*i];
            wire [1:0] tb = op_b[2*i + 1 : 2*i];

            assign neg_a_res[2*i + 1 : 2*i] = {ta[0], ta[1]};
            assign and_res[2*i + 1 : 2*i] =
                ((ta == 2'b01) || (tb == 2'b01)) ? 2'b01 :
                ((ta == 2'b00) || (tb == 2'b00)) ? 2'b00 : 2'b10;
            assign or_res[2*i + 1 : 2*i] =
                ((ta == 2'b10) || (tb == 2'b10)) ? 2'b10 :
                ((ta == 2'b00) || (tb == 2'b00)) ? 2'b00 : 2'b01;
            assign xor_res[2*i + 1 : 2*i] = stage1_sum[2*i + 1 : 2*i];
        end
    endgenerate

    reg [1:0] msd_sign;
    integer k;
    always @(*) begin
        msd_sign = 2'b00;
        for (k = 0; k < 24; k = k + 1) begin
            if (final_sum[2*k + 1 : 2*k] != 2'b00)
                msd_sign = final_sum[2*k + 1 : 2*k];
        end
    end

    always @(*) begin
        flag_ovf = 1'b0;
        case (opcode)
            8'h01:   result = op_a;
            8'h02,
            8'h03: begin
                     result   = final_sum;
                     flag_ovf = (stage1_cout[47:46] != 2'b00) || (final_cout[47:46] != 2'b00);
                   end
            8'h05:   result = and_res;
            8'h06:   result = or_res;
            8'h07:   result = xor_res;
            8'h08:   result = neg_a_res;
            8'h0E:   result = {46'b0, msd_sign};
            default: result = 48'b0;
        endcase
    end

    assign flag_zero = (result == 48'b0);
    assign flag_neg  = (msd_sign == 2'b01);
    assign flag_trap = (|trap_stage1) | (|trap_stage2);

endmodule
`default_nettype wire
