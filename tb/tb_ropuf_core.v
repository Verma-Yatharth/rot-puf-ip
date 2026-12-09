`timescale 1ns/1ps

module tb_ro_puf_core;

    reg  clk   = 1'b0;
    reg  rst_n = 1'b0;
    reg  start = 1'b0;
    reg  ro_a  = 1'b0;
    reg  ro_b  = 1'b0;
    wire response_bit;
    wire done;

    integer half_period_a = 4;
    integer half_period_b = 5;

    ro_puf_core #(
        .WINDOW_CYCLES(16'd100)
    ) dut (
        .clk          (clk),
        .rst_n        (rst_n),
        .start        (start),
        .ro_a         (ro_a),
        .ro_b         (ro_b),
        .response_bit (response_bit),
        .done         (done)
    );

    always #5 clk = ~clk;
    always #(half_period_a) ro_a = ~ro_a;
    always #(half_period_b) ro_b = ~ro_b;

    initial begin
        $dumpfile("puf_sim.vcd");
        $dumpvars(0, tb_ro_puf_core);

        #20;
        rst_n = 1'b1;

        @(negedge clk);
        start = 1'b1;
        @(negedge clk);
        start = 1'b0;

        @(posedge done);
        #1;
        $display("Trial 1 (RO A faster): cnt_a=%0d, cnt_b=%0d -> response_bit=%b",
                 dut.cnt_a, dut.cnt_b, response_bit);

        half_period_a = 6;
        half_period_b = 4;

        @(negedge clk);
        start = 1'b1;
        @(negedge clk);
        start = 1'b0;

        @(posedge done);
        #1;
        $display("Trial 2 (RO B faster): cnt_a=%0d, cnt_b=%0d -> response_bit=%b",
                 dut.cnt_a, dut.cnt_b, response_bit);

        #20;
        $finish;
    end

endmodule
