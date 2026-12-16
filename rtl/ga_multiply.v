// rtl/ga_multiply.v
// 4-Stage Pipelined Clifford Algebra G(3,0,0) Multivector Geometric Product Accelerator
// Basis order (bitmask index): 0:1, 1:e1, 2:e2, 3:e12, 4:e3, 5:e13, 6:e23, 7:e123
`default_nettype none

module ga_multiply #(
    parameter COMP_WIDTH = 16,
    parameter FRAC_BITS  = 8
)(
    input  wire                      clk,
    input  wire                      rst_n,
    input  wire                      valid_in,
    input  wire [8*COMP_WIDTH-1 : 0] a_bus,
    input  wire [8*COMP_WIDTH-1 : 0] b_bus,
    output reg                       valid_out,
    output reg  [8*COMP_WIDTH-1 : 0] c_bus
);

    localparam [63:0] CAYLEY_SIGN_MASK = 64'hCCCC_6666_AAAA_0000;

    wire signed [COMP_WIDTH-1:0] A [0:7];
    wire signed [COMP_WIDTH-1:0] B [0:7];
    genvar g;
    generate
        for (g = 0; g < 8; g = g + 1) begin : gen_unpack
            assign A[g] = a_bus[g*COMP_WIDTH +: COMP_WIDTH];
            assign B[g] = b_bus[g*COMP_WIDTH +: COMP_WIDTH];
        end
    endgenerate

    reg [3:0] valid_pipe;
    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) valid_pipe <= 4'b0000;
        else        valid_pipe <= {valid_pipe[2:0], valid_in};
    end

    reg signed [COMP_WIDTH-1:0] s1_A [0:7];
    reg signed [COMP_WIDTH-1:0] s1_B [0:7];
    integer i, j;
    always @(posedge clk) begin
        for (i = 0; i < 8; i = i + 1) begin
            s1_A[i] <= A[i];
            s1_B[i] <= B[i];
        end
    end

    reg signed [2*COMP_WIDTH-1:0] s2_prod [0:7][0:7];
    always @(posedge clk) begin
        for (i = 0; i < 8; i = i + 1) begin
            for (j = 0; j < 8; j = j + 1) begin
                if (CAYLEY_SIGN_MASK[(i << 3) | j])
                    s2_prod[i ^ j][i] <= -(s1_A[i] * s1_B[j]);
                else
                    s2_prod[i ^ j][i] <=  (s1_A[i] * s1_B[j]);
            end
        end
    end

    reg signed [2*COMP_WIDTH+2:0] s3_sum [0:7];
    always @(posedge clk) begin
        for (i = 0; i < 8; i = i + 1) begin
            s3_sum[i] <= (s2_prod[i][0] + s2_prod[i][1]) +
                         (s2_prod[i][2] + s2_prod[i][3]) +
                         (s2_prod[i][4] + s2_prod[i][5]) +
                         (s2_prod[i][6] + s2_prod[i][7]);
        end
    end

    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            valid_out <= 1'b0;
            c_bus     <= {(8*COMP_WIDTH){1'b0}};
        end else begin
            valid_out <= valid_pipe[2];
            for (i = 0; i < 8; i = i + 1) begin
                c_bus[i*COMP_WIDTH +: COMP_WIDTH] <= s3_sum[i][FRAC_BITS + COMP_WIDTH - 1 : FRAC_BITS];
            end
        end
    end

endmodule
`default_nettype wire
