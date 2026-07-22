module alu_logic_unit #(
    parameter int WIDTH = 8
)(
    input  logic [WIDTH-1:0] a,
    input  logic [WIDTH-1:0] b,

    output logic [WIDTH-1:0] and_result,
    output logic [WIDTH-1:0] or_result,
    output logic [WIDTH-1:0] xor_result
);

    assign and_result = a & b;
    assign or_result  = a | b;
    assign xor_result = a ^ b;

endmodule
