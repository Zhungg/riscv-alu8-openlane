`timescale 1ns/1ps

module tb_reset_probe_v5;

    logic       clk        = 1'b0;
    logic       rst_n      = 1'b1;
    logic       en         = 1'b0;
    logic       scan_en    = 1'b0;
    logic [7:0] a          = 8'h00;
    logic [7:0] b          = 8'h00;
    logic [3:0] alucontrol = 4'b0000;

    wire [7:0] result;

    supply1 vccd1;
    supply0 vssd1;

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

    always #3.5 clk = ~clk;

    initial begin
        $display("[PROBE] vccd1=%b vssd1=%b", vccd1, vssd1);
        $monitor(
            "[PROBE] time=%0t clk=%b rst_n=%b en=%b scan=%b result=%h",
            $time, clk, rst_n, en, scan_en, result
        );

        // Tạo cạnh xuống reset rõ ràng sau khi nguồn ổn định.
        #10.0;
        rst_n = 1'b0;

        // Giữ reset lâu hơn nhiều chu kỳ.
        #50.0;

        if (result !== 8'h00) begin
            $fatal(
                1,
                "RESET PROBE FAILED: result=%h",
                result
            );
        end

        $display("RESET PROBE PASSED");

        // Kiểm tra hoạt động sau khi nhả reset.
        @(negedge clk);
        rst_n      = 1'b1;
        en         = 1'b1;
        a          = 8'h12;
        b          = 8'h34;
        alucontrol = 4'b0000;

        @(posedge clk);
        #2.0;

        if (result !== 8'h46) begin
            $fatal(
                1,
                "POST-RESET ADD FAILED: result=%h expected=46",
                result
            );
        end

        $display("POST-RESET ADD PASSED");
        $finish;
    end

endmodule
