`timescale 1ns/1ps

module tb_alu_8bit_sdf_v5;

    localparam real CLOCK_PERIOD = 7.0;
    localparam real INPUT_DELAY  = 1.4;
    localparam real SAMPLE_DELAY = 2.0;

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

    logic       clk        = 1'b0;
    logic       rst_n      = 1'b1;
    logic       en         = 1'b0;
    logic       scan_en    = 1'b0;
    logic [7:0] a          = 8'h00;
    logic [7:0] b          = 8'h00;
    logic [3:0] alucontrol = ALU_ADD;

    logic [7:0] result;

    supply1 vccd1;
    supply0 vssd1;

    logic [7:0] expected_result = 8'h00;

    integer tests_run = 0;
    integer errors    = 0;
    integer index;

    logic [31:0] random_word;
    int unsigned prng_state = 32'h1bad_f00d;

    alu_8bit dut (
        .clk        (clk),
        .en         (en),
        .rst_n      (rst_n),
        .scan_en    (scan_en),
        .vccd1      (vccd1),
        .vssd1      (vssd1),
        .a          (a),
        .alucontrol (alucontrol),
        .b          (b),
        .result     (result)
    );

    always #(CLOCK_PERIOD / 2.0) clk = ~clk;

    initial begin
`ifdef SDF_PATH
        $display("[SDF] Annotating: %s", `SDF_PATH);
        $sdf_annotate(`SDF_PATH, dut);
`else
        $fatal(1, "SDF_PATH is not defined");
`endif
    end

    function automatic logic [31:0] prng_next;
        begin
            prng_state =
                (prng_state * 32'd1664525)
                + 32'd1013904223;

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
                ALU_ADD:
                    golden_model = in_a + in_b;

                ALU_SLL:
                    golden_model =
                        in_a << in_b[2:0];

                ALU_SLT:
                    golden_model =
                        ($signed(in_a) < $signed(in_b))
                        ? 8'h01 : 8'h00;

                ALU_SLTU:
                    golden_model =
                        (in_a < in_b)
                        ? 8'h01 : 8'h00;

                ALU_XOR:
                    golden_model = in_a ^ in_b;

                ALU_SRL:
                    golden_model =
                        in_a >> in_b[2:0];

                ALU_OR:
                    golden_model = in_a | in_b;

                ALU_AND:
                    golden_model = in_a & in_b;

                ALU_SUB:
                    golden_model = in_a - in_b;

                ALU_ROL:
                    golden_model =
                        (in_a << in_b[2:0])
                        | (in_a >> (3'd0 - in_b[2:0]));

                ALU_ROR:
                    golden_model =
                        (in_a >> in_b[2:0])
                        | (in_a << (3'd0 - in_b[2:0]));

                ALU_BSET:
                    golden_model =
                        in_a | (8'h01 << in_b[2:0]);

                ALU_BCLR:
                    golden_model =
                        in_a & ~(8'h01 << in_b[2:0]);

                ALU_SRA:
                    golden_model =
                        $signed(in_a) >>> in_b[2:0];

                ALU_BINV:
                    golden_model =
                        in_a ^ (8'h01 << in_b[2:0]);

                ALU_BEXT:
                    golden_model =
                        {7'b0000000, in_a[in_b[2:0]]};

                default:
                    golden_model = 8'h00;
            endcase
        end
    endfunction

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
            /*
             * Drive INPUT_DELAY sau cạnh lên trước đó.
             * Dữ liệu có CLOCK_PERIOD-INPUT_DELAY = 5.6 ns
             * để tới DFF, khớp constraint trong SDC.
             */
            @(posedge clk);
            #(INPUT_DELAY);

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

            /*
             * Capture ở cạnh lên kế tiếp và chờ clock-to-Q,
             * clock-tree delay cùng output-buffer delay.
             */
            @(posedge clk);
            #(SAMPLE_DELAY);

            tests_run = tests_run + 1;

            if (result !== expected_result) begin
                errors = errors + 1;

                $display(
                    "[SDF FAIL] %s time=%0t",
                    label,
                    $time
                );

                $display(
                    "  in: en=%b scan=%b a=%h b=%h ctrl=%b",
                    in_en,
                    in_scan_en,
                    in_a,
                    in_b,
                    ctrl
                );

                $display(
                    "  DUT result=%h expected=%h",
                    result,
                    expected_result
                );
            end
        end
    endtask

    initial begin
        $dumpfile("alu_sdf_v5.vcd");
        $dumpvars(0, tb_alu_8bit_sdf_v5);

        /*
         * Tạo một cạnh reset thật tại t=1 ns để các primitive
         * gate-level nhận được sự kiện asynchronous reset.
         */
        #1.0;
        rst_n = 1'b0;

        repeat (10) @(posedge clk);

        @(negedge clk);
        #1.0;

        $display(
            "[SDF RESET] result=%h",
            result
        );

        if (result !== 8'h00) begin
            $fatal(
                1,
                "SDF reset failed: result=%h",
                result
            );
        end

        expected_result = 8'h00;
        rst_n = 1'b1;

        /*
         * Directed test: toàn bộ 16 opcode.
         */
        apply_and_check(
            1, 0, 8'hff, 8'h01, ALU_ADD, "ADD"
        );

        apply_and_check(
            1, 0, 8'h81, 8'h01, ALU_SLL, "SLL"
        );

        apply_and_check(
            1, 0, 8'h80, 8'h7f, ALU_SLT, "SLT"
        );

        apply_and_check(
            1, 0, 8'hff, 8'h01, ALU_SLTU, "SLTU"
        );

        apply_and_check(
            1, 0, 8'haa, 8'h55, ALU_XOR, "XOR"
        );

        apply_and_check(
            1, 0, 8'h80, 8'h07, ALU_SRL, "SRL"
        );

        apply_and_check(
            1, 0, 8'h80, 8'h01, ALU_OR, "OR"
        );

        apply_and_check(
            1, 0, 8'haa, 8'h0f, ALU_AND, "AND"
        );

        apply_and_check(
            1, 0, 8'h00, 8'h01, ALU_SUB, "SUB"
        );

        apply_and_check(
            1, 0, 8'h81, 8'h01, ALU_ROL, "ROL"
        );

        apply_and_check(
            1, 0, 8'h81, 8'h01, ALU_ROR, "ROR"
        );

        apply_and_check(
            1, 0, 8'h00, 8'h07, ALU_BSET, "BSET"
        );

        apply_and_check(
            1, 0, 8'hff, 8'h03, ALU_BCLR, "BCLR"
        );

        apply_and_check(
            1, 0, 8'h80, 8'h07, ALU_SRA, "SRA"
        );

        apply_and_check(
            1, 0, 8'h00, 8'h04, ALU_BINV, "BINV"
        );

        apply_and_check(
            1, 0, 8'h80, 8'h07, ALU_BEXT, "BEXT-1"
        );

        apply_and_check(
            1, 0, 8'h80, 8'h00, ALU_BEXT, "BEXT-0"
        );

        /*
         * Clock-enable hold và scan-enable bypass.
         */
        apply_and_check(
            0, 0, 8'h12, 8'h34, ALU_ADD, "HOLD"
        );

        apply_and_check(
            0, 1, 8'h12, 8'h34, ALU_ADD, "SCAN"
        );

        /*
         * Deterministic random regression.
         */
        for (index = 0; index < 512; index = index + 1) begin
            random_word = prng_next();

            apply_and_check(
                random_word[0],
                random_word[1],
                random_word[15:8],
                random_word[23:16],
                random_word[27:24],
                "RANDOM"
            );
        end

        $display(
            "SDF V5 tests=%0d errors=%0d",
            tests_run,
            errors
        );

        if (errors != 0) begin
            $fatal(
                1,
                "SDF V5 verification failed"
            );
        end

        $display("SDF V5 VERIFICATION PASSED");
        $finish;
    end

endmodule
