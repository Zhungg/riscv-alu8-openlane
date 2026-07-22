module alu_bitmanip_unit #(
    parameter int WIDTH = 8,
    parameter int SHAMT_WIDTH =
        (WIDTH <= 1) ? 1 : $clog2(WIDTH)
)(
    input  logic [WIDTH-1:0]       a,
    input  logic [SHAMT_WIDTH-1:0] bit_index,

    output logic [WIDTH-1:0]       bset_result,
    output logic [WIDTH-1:0]       bclr_result,
    output logic [WIDTH-1:0]       binv_result,
    output logic                   bext_bit
);

    localparam logic [WIDTH-1:0] ONE =
        {{(WIDTH-1){1'b0}}, 1'b1};

    logic [WIDTH-1:0] bit_mask;

    assign bit_mask = ONE << bit_index;

    assign bset_result = a | bit_mask;
    assign bclr_result = a & ~bit_mask;
    assign binv_result = a ^ bit_mask;

    assign bext_bit = a[bit_index];

endmodule
