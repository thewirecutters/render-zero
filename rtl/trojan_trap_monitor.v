// rtl/trojan_trap_monitor.v
// Hardware Trojan & Fault Supervisory Monitor
`default_nettype none

module trojan_trap_monitor (
    input  wire        clk,
    input  wire        rst_n,
    input  wire        jtag_tck_active,
    input  wire        cycle_time_exceeded,
    input  wire        protected_addr_write,
    input  wire        dual_rail_fault,
    output reg  [2:0]  trap_code,
    output wire        system_halted
);
    localparam TRAP_NONE    = 3'd0;
    localparam TRAP_JTAG    = 3'd1;
    localparam TRAP_TIMING  = 3'd2;
    localparam TRAP_ADDR    = 3'd3;
    localparam TRAP_PATTERN = 3'd4;

    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            trap_code <= TRAP_NONE;
        end else if (trap_code == TRAP_NONE) begin
            if (dual_rail_fault)           trap_code <= TRAP_PATTERN;
            else if (jtag_tck_active)      trap_code <= TRAP_JTAG;
            else if (protected_addr_write) trap_code <= TRAP_ADDR;
            else if (cycle_time_exceeded)  trap_code <= TRAP_TIMING;
        end
    end

    assign system_halted = (trap_code != TRAP_NONE);
endmodule
`default_nettype wire
