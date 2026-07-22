module alu_core #(
    parameter int WIDTH = 8
)(
    input  logic [WIDTH-1:0] a,
    input  logic [WIDTH-1:0] b,
    input  logic [3:0]       alucontrol,

    output logic [WIDTH-1:0] next_result
);

    localparam int SHAMT_WIDTH =
        (WIDTH <= 1) ? 1 : $clog2(WIDTH);

    localparam logic [3:0] ALU_ADD  = 4'b0000;
    localparam logic [3:0] ALU_SLL  = 4'b0001;
    localparam logic [3:0] ALU_SLT  = 4'b0010;
    localparam logic [3:0] ALU_SLTU = 4'b0011;
    localparam logic [3:0] ALU_XOR  = 4'b0100;
    localparam logic [3:0] ALU_SRL  = 4'b0101;
    localparam logic [3:0] ALU_OR   = 4'b0110;
    localparam logic [3:0] ALU_AND  = 4'b0111;
    localparam logic [3:0] ALU_SUB  = 4'b1000;
    localparam logic [3:0] ALU_ROL  = 4'b1001;
    localparam logic [3:0] ALU_ROR  = 4'b1010;
    localparam logic [3:0] ALU_BSET = 4'b1011;
    localparam logic [3:0] ALU_BCLR = 4'b1100;
    localparam logic [3:0] ALU_SRA  = 4'b1101;
    localparam logic [3:0] ALU_BINV = 4'b1110;
    localparam logic [3:0] ALU_BEXT = 4'b1111;

    logic do_sub;

    logic [WIDTH-1:0] addsub_result;
    logic             addsub_overflow;
    logic             addsub_borrow;

    logic [WIDTH-1:0] and_result;
    logic [WIDTH-1:0] or_result;
    logic [WIDTH-1:0] xor_result;

    logic [SHAMT_WIDTH-1:0] shift_amount;
    logic [WIDTH-1:0]       shift_result;
    logic                   shift_left_mode;
    logic                   shift_rotate_mode;
    logic                   shift_arithmetic_mode;

    logic slt_less;
    logic sltu_less;

    logic [WIDTH-1:0] bset_result;
    logic [WIDTH-1:0] bclr_result;
    logic [WIDTH-1:0] binv_result;
    logic             bext_bit;

    /*
     * addsub_result chỉ được quan sát bởi ADD/SUB/SLT/SLTU.
     * Với các opcode còn lại, do_sub là trạng thái don't-care.
     */
    assign do_sub =
        alucontrol[3] | alucontrol[1];

    /*
     * RISC-V shift amount sử dụng log2(WIDTH) bit thấp của b.
     */
    assign shift_amount = b[SHAMT_WIDTH-1:0];

    /*
     * Các mode chỉ được quan sát khi một shift/rotate opcode
     * được chọn ở result mux. Các opcode khác là don't-care.
     */
    assign shift_left_mode =
        ~alucontrol[2] & alucontrol[0];

    assign shift_rotate_mode =
        alucontrol[3] & ~alucontrol[2];

    assign shift_arithmetic_mode =
        alucontrol[3] & alucontrol[2];

    alu_addsub_unit #(
        .WIDTH(WIDTH)
    ) u_addsub (
        .a         (a),
        .b         (b),
        .do_sub    (do_sub),
        .result    (addsub_result),
        .overflow  (addsub_overflow),
        .borrow    (addsub_borrow)
    );

    alu_logic_unit #(
        .WIDTH(WIDTH)
    ) u_logic (
        .a          (a),
        .b          (b),
        .and_result (and_result),
        .or_result  (or_result),
        .xor_result (xor_result)
    );

    alu_shift_unit #(
        .WIDTH       (WIDTH),
        .SHAMT_WIDTH (SHAMT_WIDTH)
    ) u_shift (
        .a               (a),
        .shift_amount    (shift_amount),
        .shift_left      (shift_left_mode),
        .rotate_mode     (shift_rotate_mode),
        .arithmetic_mode (shift_arithmetic_mode),
        .shift_result    (shift_result)
    );

    alu_compare_unit #(
        .WIDTH(WIDTH)
    ) u_compare (
        .sub_result   (addsub_result),
        .sub_overflow (addsub_overflow),
        .sub_borrow   (addsub_borrow),
        .slt_less     (slt_less),
        .sltu_less    (sltu_less)
    );


    alu_bitmanip_unit #(
        .WIDTH       (WIDTH),
        .SHAMT_WIDTH (SHAMT_WIDTH)
    ) u_bitmanip (
        .a           (a),
        .bit_index   (shift_amount),
        .bset_result (bset_result),
        .bclr_result (bclr_result),
        .binv_result (binv_result),
        .bext_bit    (bext_bit)
    );

    always_comb begin
        next_result = '0;

        case (alucontrol)
            ALU_ADD,
            ALU_SUB:
                next_result = addsub_result;

            ALU_SLL,
            ALU_SRL,
            ALU_SRA,
            ALU_ROL,
            ALU_ROR:
                next_result = shift_result;

            ALU_SLT:
                next_result =
                    {{(WIDTH-1){1'b0}}, slt_less};

            ALU_SLTU:
                next_result =
                    {{(WIDTH-1){1'b0}}, sltu_less};

            ALU_XOR:
                next_result = xor_result;

            ALU_OR:
                next_result = or_result;

            ALU_AND:
                next_result = and_result;

            ALU_BSET:
                next_result = bset_result;

            ALU_BCLR:
                next_result = bclr_result;

            ALU_BINV:
                next_result = binv_result;

            ALU_BEXT:
                next_result =
                    {{(WIDTH-1){1'b0}}, bext_bit};

        endcase
    end

endmodule
