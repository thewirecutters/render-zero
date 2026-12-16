// rtl/top.v
// Render Zero Top-Level FPGA Node (27 MHz Crystal, 1.7 Hz LED, ATtiny85 Heartbeat)
`default_nettype none

module top (
    input  wire clk_27m,
    input  wire rst_btn_n,
    input  wire jtag_detect_in,
    output reg  led_1p7hz_n,
    output reg  wdog_heartbeat,
    output wire trap_alarm_led_n
);

    localparam [22:0] LED_TOGGLE_CYCLES  = 23'd7_941_176;
    localparam [21:0] WDOG_TOGGLE_CYCLES = 22'd2_700_000;

    wire [2:0]  trap_code;
    wire        sys_halted;
    wire        alu_trap;
    wire [47:0] alu_res;

    rbns_alu_24trit u_alu (
        .opcode   (8'h02),
        .op_a     (48'h0000_0000_0296),
        .op_b     (48'h0000_0000_0169),
        .result   (alu_res),
        .flag_zero(),
        .flag_neg (),
        .flag_ovf (),
        .flag_trap(alu_trap)
    );

    trojan_trap_monitor u_trap (
        .clk                 (clk_27m),
        .rst_n               (rst_btn_n),
        .jtag_tck_active     (jtag_detect_in),
        .cycle_time_exceeded (1'b0),
        .protected_addr_write(1'b0),
        .dual_rail_fault     (alu_trap),
        .trap_code           (trap_code),
        .system_halted       (sys_halted)
    );

    reg [22:0] led_cnt;
    reg [21:0] wdog_cnt;

    always @(posedge clk_27m or negedge rst_btn_n) begin
        if (!rst_btn_n) begin
            led_cnt        <= 23'd0;
            wdog_cnt       <= 22'd0;
            led_1p7hz_n    <= 1'b1;
            wdog_heartbeat <= 1'b0;
        end else if (!sys_halted) begin
            if (led_cnt >= LED_TOGGLE_CYCLES - 1) begin
                led_cnt     <= 23'd0;
                led_1p7hz_n <= ~led_1p7hz_n;
            end else begin
                led_cnt <= led_cnt + 1'b1;
            end

            if (wdog_cnt >= WDOG_TOGGLE_CYCLES - 1) begin
                wdog_cnt       <= 22'd0;
                wdog_heartbeat <= ~wdog_heartbeat;
            end else begin
                wdog_cnt <= wdog_cnt + 1'b1;
            end
        end
    end

    assign trap_alarm_led_n = ~sys_halted;

endmodule
`default_nettype wire
