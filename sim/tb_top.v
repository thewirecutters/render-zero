// sim/tb_top.v — Behavioral RTL Testbench for RBNS ALU, Trojan Trap, and Clifford G(3,0,0)
`timescale 1ns/1ps

module tb_top;
    reg  [7:0]  opcode;
    reg  [47:0] op_a;
    reg  [47:0] op_b;
    wire [47:0] result;
    wire        flag_zero, flag_neg, flag_ovf, flag_trap;

    rbns_alu_24trit dut_alu (
        .opcode   (opcode),
        .op_a     (op_a),
        .op_b     (op_b),
        .result   (result),
        .flag_zero(flag_zero),
        .flag_neg (flag_neg),
        .flag_ovf (flag_ovf),
        .flag_trap(flag_trap)
    );

    reg clk = 1'b0;
    reg rst_n = 1'b0;
    reg valid_in = 1'b0;
    reg [127:0] ga_a = 128'b0;
    reg [127:0] ga_b = 128'b0;
    wire valid_out;
    wire [127:0] ga_c;

    always #5 clk = ~clk;

    ga_multiply #(.COMP_WIDTH(16), .FRAC_BITS(8)) dut_ga (
        .clk      (clk),
        .rst_n    (rst_n),
        .valid_in (valid_in),
        .a_bus    (ga_a),
        .b_bus    (ga_b),
        .valid_out(valid_out),
        .c_bus    (ga_c)
    );

    initial begin
        // 1. Verify ADD: (+1) + (-1) == 0 with zero trap
        opcode = 8'h02;
        op_a   = 48'h0000_0000_0002; // trit0 = +1 (2'b10)
        op_b   = 48'h0000_0000_0001; // trit0 = -1 (2'b01)
        #10;
        if (!flag_zero || flag_trap) begin
            $display("FAIL: RBNS (+1)+(-1) expected zero without trap");
            $finish(1);
        end

        // 2. Verify Dual-Rail (1,1) Trap Trigger
        op_a = 48'h0000_0000_0003; // forbidden 2'b11
        #10;
        if (!flag_trap) begin
            $display("FAIL: RBNS failed to assert flag_trap on forbidden 2'b11");
            $finish(1);
        end

        // 3. Verify Clifford G(3,0,0): e1 * e2 = +e12 in Q8.8 (1.0 = 16'h0100)
        rst_n = 1'b0;
        #20;
        rst_n = 1'b1;
        @(posedge clk);
        ga_a = 128'b0;
        ga_b = 128'b0;
        ga_a[1*16 +: 16] = 16'h0100; // +1.0 * e1
        ga_b[2*16 +: 16] = 16'h0100; // +1.0 * e2
        valid_in = 1'b1;
        @(posedge clk);
        valid_in = 1'b0;

        repeat (5) @(posedge clk);
        if (ga_c[3*16 +: 16] !== 16'h0100) begin
            $display("FAIL: G(3,0,0) e1*e2 expected +1.0*e12 (0x0100), got 0x%h", ga_c[3*16 +: 16]);
            $finish(1);
        end

        $display("RTL TESTBENCH PASSED: RBNS ALU, Dual-Rail Trap & G(3,0,0) Pipeline verified.");
        $finish(0);
    end
endmodule
