module alu_compare_unit #(
    parameter int WIDTH = 8
)(
    input  logic [WIDTH-1:0] sub_result,
    input  logic             sub_overflow,
    input  logic             sub_borrow,

    output logic             slt_less,
    output logic             sltu_less
);

    /*
     * Signed comparison:
     * a < b khi sign(a-b) XOR overflow bằng 1.
     */
    assign slt_less =
        sub_result[WIDTH-1] ^ sub_overflow;

    /*
     * Unsigned comparison:
     * a < b khi phép trừ a-b phát sinh borrow.
     */
    assign sltu_less = sub_borrow;

endmodule
