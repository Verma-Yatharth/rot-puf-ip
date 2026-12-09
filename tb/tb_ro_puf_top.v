`timescale 1ns/1ps

module tb_ro_puf_top;

    reg        clk       = 1'b0;
    reg        rst_n     = 1'b0;
    reg        start     = 1'b0;
    reg  [3:0] challenge = 4'b0000;
    wire       response_bit;
    wire       done;

    reg  [3:0] secret_key = 4'b0000;

    ro_puf_top #(
        .WINDOW_CYCLES(16'd100)
    ) dut (
        .clk          (clk),
        .rst_n        (rst_n),
        .start        (start),
        .challenge    (challenge),
        .response_bit (response_bit),
        .done         (done)
    );

    always #5 clk = ~clk;

    initial begin
        #20;
        rst_n = 1'b1;
        #20;

        // Bit 0: Challenge 0000 (RO A0 vs RO B0)
        @(negedge clk);
        challenge = 4'b0000;
        start     = 1'b1;
        @(negedge clk);
        start     = 1'b0;
        @(posedge done);
        #1;
        secret_key[0] = response_bit;
        $display("Challenge %b -> bit 0 = %b", challenge, response_bit);

        // Bit 1: Challenge 0101 (RO A1 vs RO B1)
        @(negedge clk);
        challenge = 4'b0101;
        start     = 1'b1;
        @(negedge clk);
        start     = 1'b0;
        @(posedge done);
        #1;
        secret_key[1] = response_bit;
        $display("Challenge %b -> bit 1 = %b", challenge, response_bit);

        // Bit 2: Challenge 1010 (RO A2 vs RO B2)
        @(negedge clk);
        challenge = 4'b1010;
        start     = 1'b1;
        @(negedge clk);
        start     = 1'b0;
        @(posedge done);
        #1;
        secret_key[2] = response_bit;
        $display("Challenge %b -> bit 2 = %b", challenge, response_bit);

        // Bit 3: Challenge 1111 (RO A3 vs RO B3)
        @(negedge clk);
        challenge = 4'b1111;
        start     = 1'b1;
        @(negedge clk);
        start     = 1'b0;
        @(posedge done);
        #1;
        secret_key[3] = response_bit;
        $display("Challenge %b -> bit 3 = %b", challenge, response_bit);

        $display("-----------------------------------------");
        $display("Generated 4-bit PUF Key: %b (Hex: 0x%h)", secret_key, secret_key);
        #20;
        $finish;
    end

endmodule
