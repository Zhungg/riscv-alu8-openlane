`timescale 1ns/1ps

module tb_alu_8bit;

    localparam real CLOCK_PERIOD = 7.0;

    localparam logic [3:0] ALU_ADD  = 4'b0_000;
    localparam logic [3:0] ALU_SUB  = 4'b1_000;
    localparam logic [3:0] ALU_ROL  = 4'b1_001;
    localparam logic [3:0] ALU_ROR  = 4'b1_010;
    localparam logic [3:0] ALU_BSET = 4'b1_011;
    localparam logic [3:0] ALU_BCLR = 4'b1_100;
    localparam logic [3:0] ALU_BINV = 4'b1_110;
    localparam logic [3:0] ALU_BEXT = 4'b1_111;
    localparam logic [3:0] ALU_SLL  = 4'b0_001;
    localparam logic [3:0] ALU_SLT  = 4'b0_010;
    localparam logic [3:0] ALU_SLTU = 4'b0_011;
    localparam logic [3:0] ALU_XOR  = 4'b0_100;
    localparam logic [3:0] ALU_SRL  = 4'b0_101;
    localparam logic [3:0] ALU_SRA  = 4'b1_101;
    localparam logic [3:0] ALU_OR   = 4'b0_110;
    localparam logic [3:0] ALU_AND  = 4'b0_111;

    logic       clk        = 1'b0;
    logic       rst_n      = 1'b1;
    logic       en         = 1'b0;
    logic       scan_en    = 1'b0;
    logic [7:0] a          = 8'h00;
    logic [7:0] b          = 8'h00;
    logic [3:0] alucontrol = ALU_ADD;

    logic [7:0] result;

    logic [7:0] expected_result = 8'h00;

    integer tests_run = 0;
    integer errors    = 0;

    int unsigned prng_state = 32'h1bad_f00d;

    alu_8bit dut (
        .clk       (clk),
        .rst_n     (rst_n),
        .en        (en),
        .scan_en   (scan_en),
        .a         (a),
        .b         (b),
        .alucontrol(alucontrol),
        .result    (result)
    );

    always #(CLOCK_PERIOD / 2.0) clk = ~clk;

    function automatic logic [31:0] prng_next;
        begin
            prng_state =
                (prng_state * 32'd1664525) +
                32'd1013904223;

            prng_next = prng_state;
        end
    endfunction

    function automatic logic [7:0] golden_model(
        input logic [7:0] in_a,
        input logic [7:0] in_b,
        input logic [3:0] ctrl
    );
        begin
            golden_model = 8'h00;

            case (ctrl)
                ALU_ADD: begin
                    golden_model = in_a + in_b;
                end

                ALU_SUB: begin
                    golden_model = in_a - in_b;
                end

                ALU_SLL: begin
                    golden_model = in_a << in_b[2:0];
                end

                ALU_SLT: begin
                    golden_model =
                        ($signed(in_a) < $signed(in_b)) ?
                        8'h01 : 8'h00;
                end

                ALU_SLTU: begin
                    golden_model =
                        (in_a < in_b) ? 8'h01 : 8'h00;
                end

                ALU_XOR: begin
                    golden_model = in_a ^ in_b;
                end

                ALU_SRL: begin
                    golden_model = in_a >> in_b[2:0];
                end

                ALU_SRA: begin
                    golden_model =
                        $signed(in_a) >>> in_b[2:0];
                end

                ALU_OR: begin
                    golden_model = in_a | in_b;
                end

                ALU_AND: begin
                    golden_model = in_a & in_b;
                end

                ALU_ROL: begin
                    golden_model =
                        (in_a << in_b[2:0]) |
                        (in_a >> (3'd0 - in_b[2:0]));
                end

                ALU_ROR: begin
                    golden_model =
                        (in_a >> in_b[2:0]) |
                        (in_a << (3'd0 - in_b[2:0]));
                end

                ALU_BSET: begin
                    golden_model =
                        in_a | (8'h01 << in_b[2:0]);
                end

                ALU_BCLR: begin
                    golden_model =
                        in_a & ~(8'h01 << in_b[2:0]);
                end

                ALU_BINV: begin
                    golden_model =
                        in_a ^ (8'h01 << in_b[2:0]);
                end

                ALU_BEXT: begin
                    golden_model =
                        {7'b0000000, in_a[in_b[2:0]]};
                end

            endcase
        end
    endfunction

    task automatic check_current(
        input string label
    );
        begin
            tests_run = tests_run + 1;

            if (result !== expected_result) begin
                errors = errors + 1;

                $display(
                    "[RTL FAIL] %s time=%0t",
                    label,
                    $time
                );

                $display(
                    "  in:  en=%b scan=%b a=%h b=%h ctrl=%b",
                    en,
                    scan_en,
                    a,
                    b,
                    alucontrol
                );

                $display(
                    "  DUT result=%h, expected=%h",
                    result,
                    expected_result
                );
            end
        end
    endtask

    task automatic apply_and_check(
        input logic       in_en,
        input logic       in_scan_en,
        input logic [7:0] in_a,
        input logic [7:0] in_b,
        input logic [3:0] ctrl,
        input string      label
    );
        logic [7:0] calculated_result;

        begin
            @(negedge clk);
            #0.1;

            en         = in_en;
            scan_en    = in_scan_en;
            a          = in_a;
            b          = in_b;
            alucontrol = ctrl;

            calculated_result =
                golden_model(in_a, in_b, ctrl);

            if (in_en || in_scan_en) begin
                expected_result = calculated_result;
            end

            @(posedge clk);
            #0.1;

            check_current(label);
        end
    endtask

    initial begin : test_sequence
        logic [31:0] ra;
        logic [31:0] rb;
        logic [31:0] rc;
        logic [31:0] re;
        logic [31:0] rs;

        integer i;

        $dumpfile("alu_rtl_riscv_v5.vcd");
        $dumpvars(0, tb_alu_8bit);

        // Create a real asynchronous reset assertion edge.
        #1.0;
        rst_n = 1'b0;
        expected_result = 8'h00;

        repeat (2) @(posedge clk);
        #0.1;
        check_current("initial asynchronous reset");

        @(negedge clk);
        rst_n = 1'b1;

        // ADD and SUB wrap modulo 2^WIDTH.
        apply_and_check(
            1, 0, 8'hff, 8'h01, ALU_ADD,
            "ADD unsigned wrap"
        );

        apply_and_check(
            1, 0, 8'h7f, 8'h01, ALU_ADD,
            "ADD signed wrap"
        );

        apply_and_check(
            1, 0, 8'h00, 8'h01, ALU_SUB,
            "SUB unsigned wrap"
        );

        apply_and_check(
            1, 0, 8'h01, 8'h01, ALU_SUB,
            "SUB zero"
        );

        // Shift amount uses b[2:0] for WIDTH=8.
        apply_and_check(
            1, 0, 8'h01, 8'h07, ALU_SLL,
            "SLL by seven"
        );

        apply_and_check(
            1, 0, 8'h01, 8'h0f, ALU_SLL,
            "SLL masked shift amount"
        );

        apply_and_check(
            1, 0, 8'h80, 8'h07, ALU_SRL,
            "SRL by seven"
        );

        apply_and_check(
            1, 0, 8'h80, 8'h07, ALU_SRA,
            "SRA sign extension"
        );

        apply_and_check(
            1, 0, 8'hf0, 8'h02, ALU_SRA,
            "SRA negative by two"
        );

        // Signed comparisons.
        apply_and_check(
            1, 0, 8'h80, 8'h7f, ALU_SLT,
            "SLT negative less than positive"
        );

        apply_and_check(
            1, 0, 8'h7f, 8'h80, ALU_SLT,
            "SLT positive not less than negative"
        );

        // Unsigned comparisons.
        apply_and_check(
            1, 0, 8'h00, 8'hff, ALU_SLTU,
            "SLTU true"
        );

        apply_and_check(
            1, 0, 8'hff, 8'h00, ALU_SLTU,
            "SLTU false"
        );

        // Logical operations.
        apply_and_check(
            1, 0, 8'haa, 8'h55, ALU_XOR,
            "XOR"
        );

        apply_and_check(
            1, 0, 8'h80, 8'h01, ALU_OR,
            "OR"
        );

        apply_and_check(
            1, 0, 8'hf0, 8'h0f, ALU_AND,
            "AND"
        );

        // Clock-enable behavior.
        apply_and_check(
            0, 0, 8'h12, 8'h34, ALU_ADD,
            "enable hold"
        );

        // Test-enable override.
        apply_and_check(
            0, 1, 8'h12, 8'h34, ALU_ADD,
            "scan enable override"
        );

        // Reserved control encodings return zero.
        apply_and_check(
            1, 0, 8'hff, 8'haa, 4'b1001,
            "reserved control 1001"
        );

        apply_and_check(
            1, 0, 8'hff, 8'haa, 4'b1010,
            "reserved control 1010"
        );

        apply_and_check(
            1, 0, 8'hff, 8'haa, 4'b1011,
            "reserved control 1011"
        );

        apply_and_check(
            1, 0, 8'hff, 8'haa, 4'b1100,
            "reserved control 1100"
        );

        apply_and_check(
            1, 0, 8'hff, 8'haa, 4'b1110,
            "reserved control 1110"
        );

        apply_and_check(
            1, 0, 8'hff, 8'haa, 4'b1111,
            "reserved control 1111"
        );

        // Mid-cycle asynchronous reset.
        apply_and_check(
            1, 0, 8'h12, 8'h34, ALU_OR,
            "pre-reset state"
        );

        #0.5;
        rst_n = 1'b0;
        expected_result = 8'h00;

        #0.2;
        check_current("mid-cycle asynchronous reset");

        @(negedge clk);
        rst_n = 1'b1;

        // Deterministic random regression.
        for (i = 0; i < 10000; i = i + 1) begin
            ra = prng_next();
            rb = prng_next();
            rc = prng_next();
            re = prng_next();
            rs = prng_next();

            apply_and_check(
                re[0],
                (rs[4:0] == 5'b00000),
                ra[7:0],
                rb[7:0],
                rc[3:0],
                "deterministic random regression"
            );
        end

        $display(
            "RTL tests=%0d errors=%0d seed=0x%08h",
            tests_run,
            errors,
            32'h1bad_f00d
        );

        if (errors != 0) begin
            $fatal(
                1,
                "RTL verification failed with %0d errors",
                errors
            );
        end

        $display("RTL RISC-V ALU VERIFICATION PASSED");
        $finish;
    end

endmodule
