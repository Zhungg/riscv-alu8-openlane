
module alu_8bit #(
    parameter int WIDTH = 8
)(
    input  logic             clk,
    input  logic             rst_n,
    input  logic             en,
    input  logic             scan_en,
    input  logic [WIDTH-1:0] a,
    input  logic [WIDTH-1:0] b,
    input  logic [3:0]       alucontrol,

    output logic [WIDTH-1:0] result
);

    logic [WIDTH-1:0] next_result;
    logic             active_en;

    assign active_en = en | scan_en;

    alu_core #(
        .WIDTH(WIDTH)
    ) u_alu_core (
        .a           (a),
        .b           (b),
        .alucontrol  (alucontrol),
        .next_result (next_result)
    );

    always_ff @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            result <= '0;
        end
        else if (active_en) begin
            result <= next_result;
        end
    end

endmodule
