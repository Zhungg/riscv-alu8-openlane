module alu_shift_unit #(
    parameter int WIDTH = 8,
    parameter int SHAMT_WIDTH =
        (WIDTH <= 1) ? 1 : $clog2(WIDTH)
)(
    input  logic [WIDTH-1:0]       a,
    input  logic [SHAMT_WIDTH-1:0] shift_amount,

    input  logic                   shift_left,
    input  logic                   rotate_mode,
    input  logic                   arithmetic_mode,

    output logic [WIDTH-1:0]       shift_result
);

    logic [WIDTH-1:0] normalized_input;
    logic [WIDTH-1:0] normalized_result;
    logic             fill_bit;

    /*
     * Đảo thứ tự bit để biến phép dịch trái thành dịch phải.
     * Nhờ đó SLL và ROL dùng chung mạng barrel với SRL/SRA/ROR.
     */
    function automatic logic [WIDTH-1:0] reverse_bits(
        input logic [WIDTH-1:0] value
    );
        integer index;

        begin
            for (index = 0; index < WIDTH; index = index + 1) begin
                reverse_bits[index] = value[WIDTH-1-index];
            end
        end
    endfunction

    assign normalized_input =
        shift_left ? reverse_bits(a) : a;

    /*
     * SRA dùng sign-fill. Các phép logical dùng zero-fill.
     * rotate_mode lấy dữ liệu wrap-around nên không dùng fill_bit.
     */
    assign fill_bit =
        arithmetic_mode ? a[WIDTH-1] : 1'b0;

    /*
     * Mỗi generate block là một tầng barrel độc lập:
     * WIDTH=8 tạo ba tầng dịch 1, 2 và 4 bit.
     *
     * Dùng signal riêng trong từng generate block để tránh
     * UNOPTFLAT trên một packed/unpacked stage array.
     */
    genvar stage_index;

    generate
        for (
            stage_index = 0;
            stage_index < SHAMT_WIDTH;
            stage_index = stage_index + 1
        ) begin : g_shift_stage

            localparam int SHIFT_DISTANCE =
                (1 << stage_index);

            logic [WIDTH-1:0] stage_input;
            logic [WIDTH-1:0] shifted_value;
            logic [WIDTH-1:0] stage_output;

            if (stage_index == 0) begin : g_first_stage
                assign stage_input = normalized_input;
            end
            else begin : g_later_stage
                assign stage_input =
                    g_shift_stage[stage_index-1].stage_output;
            end

            /*
             * Rotate: các bit bị dịch ra được đưa trở lại MSB.
             * Shift: MSB được điền bằng zero hoặc sign bit.
             */
            assign shifted_value =
                rotate_mode
                ? {
                    stage_input[SHIFT_DISTANCE-1:0],
                    stage_input[WIDTH-1:SHIFT_DISTANCE]
                }
                : {
                    {SHIFT_DISTANCE{fill_bit}},
                    stage_input[WIDTH-1:SHIFT_DISTANCE]
                };

            assign stage_output =
                shift_amount[stage_index]
                ? shifted_value
                : stage_input;
        end
    endgenerate

    assign normalized_result =
        g_shift_stage[SHAMT_WIDTH-1].stage_output;

    assign shift_result =
        shift_left
        ? reverse_bits(normalized_result)
        : normalized_result;

endmodule
