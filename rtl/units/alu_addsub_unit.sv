module alu_addsub_unit #(
    parameter int WIDTH = 8
)(
    input  logic [WIDTH-1:0] a,
    input  logic [WIDTH-1:0] b,
    input  logic             do_sub,

    output logic [WIDTH-1:0] result,
    output logic             overflow,
    output logic             borrow
);

    logic [WIDTH-1:0] b_effective;
    logic [WIDTH:0]   sum_ext;
    logic             carry_out;

    /*
     * ADD: a + b
     * SUB: a + ~b + 1
     */
    assign b_effective = b ^ {WIDTH{do_sub}};

    assign sum_ext =
        {1'b0, a}
        + {1'b0, b_effective}
        + {{WIDTH{1'b0}}, do_sub};

    assign result    = sum_ext[WIDTH-1:0];
    assign carry_out = sum_ext[WIDTH];

    /*
     * Trong phép trừ bù hai:
     * carry_out = 1 nghĩa là không phát sinh borrow.
     */
    assign borrow = do_sub & ~carry_out;

    /*
     * Overflow dùng b_effective nên áp dụng cho cả ADD và SUB.
     */
    assign overflow =
        ~(a[WIDTH-1] ^ b_effective[WIDTH-1])
        & (a[WIDTH-1] ^ result[WIDTH-1]);

endmodule
