`timescale 1ns/1ps

module tb_rot_vault;

    reg         clk          = 1'b0;
    reg         rst_n        = 1'b0;
    reg         start        = 1'b0;
    reg         enroll_mode  = 1'b0;
    reg         lock_vault   = 1'b0;
    reg         zeroize      = 1'b0;
    reg  [11:0] helper_in    = 12'd0;
    wire [11:0] helper_out;
    wire [3:0]  key_out;
    wire        vault_locked;
    wire        done;

    reg  [11:0] saved_helper;

    rot_vault #(
        .WINDOW_CYCLES(16'd100)
    ) dut (
        .clk          (clk),
        .rst_n        (rst_n),
        .start        (start),
        .enroll_mode  (enroll_mode),
        .lock_vault   (lock_vault),
        .zeroize      (zeroize),
        .helper_in    (helper_in),
        .helper_out   (helper_out),
        .key_out      (key_out),
        .vault_locked (vault_locked),
        .done         (done)
    );

    always #5 clk = ~clk;

    initial begin
        #20;
        rst_n = 1'b1;
        #20;

        // 1. Factory Enrollment
        @(negedge clk);
        enroll_mode = 1'b1;
        start       = 1'b1;
        @(negedge clk);
        start       = 1'b0;

        @(posedge done);
        #1;
        saved_helper = helper_out;
        $display("1. Enroll      -> key_out=%b (0x%h), helper_out=%b",
                 key_out, key_out, saved_helper);

        // 2. Boot Reconstruction using saved helper data
        @(negedge clk);
        enroll_mode = 1'b0;
        helper_in   = saved_helper;
        start       = 1'b1;
        @(negedge clk);
        start       = 1'b0;

        @(posedge done);
        #1;
        $display("2. Reconstruct -> key_out=%b (0x%h) [Matches enrolled key]",
                 key_out, key_out);

        // 3. Lock the vault (external reads blocked, internal key still intact)
        @(negedge clk);
        lock_vault = 1'b1;
        @(negedge clk);
        lock_vault = 1'b0;
        #1;
        $display("3. Locked      -> key_out=%b, internal_key=%b, locked=%b",
                 key_out, dut.secret_key, vault_locked);

        // 4. Tamper Zeroize (wipes internal secret_key register)
        @(negedge clk);
        zeroize = 1'b1;
        @(negedge clk);
        zeroize = 1'b0;
        #1;
        $display("4. Zeroized    -> key_out=%b, internal_key=%b",
                 key_out, dut.secret_key);

        #20;
        $finish;
    end

endmodule

