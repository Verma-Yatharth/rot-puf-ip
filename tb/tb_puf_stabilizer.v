`timescale 1ns/1ps

module tb_puf_stabilizer;

    reg        enroll_mode = 1'b0;
    reg  [2:0] raw_puf     = 3'b000;
    reg  [2:0] helper_in   = 3'b000;
    wire [2:0] helper_out;
    wire       clean_key;

    reg  [2:0] saved_helper;

    puf_stabilizer dut (
        .enroll_mode (enroll_mode),
        .raw_puf     (raw_puf),
        .helper_in   (helper_in),
        .helper_out  (helper_out),
        .clean_key   (clean_key)
    );

    initial begin
        // 1. Factory Enrollment: PUF produces 110 (majority is 1)
        enroll_mode = 1'b1;
        raw_puf     = 3'b110;
        helper_in   = 3'b000;
        #10;
        saved_helper = helper_out;
        $display("1. Enroll (raw=%b)       -> clean_key=%b, saved_helper=%b",
                 raw_puf, clean_key, saved_helper);

        // 2. Normal Boot: PUF produces 110 again
        enroll_mode = 1'b0;
        raw_puf     = 3'b110;
        helper_in   = saved_helper;
        #10;
        $display("2. Normal Boot (raw=%b)  -> clean_key=%b (Recovered!)",
                 raw_puf, clean_key);

        // 3. Hot/Noisy Boot: Heat flips the left bit so raw PUF becomes 010!
        // Without helper data, majority of 010 would wrongly be 0.
        raw_puf     = 3'b010;
        helper_in   = saved_helper;
        #10;
        $display("3. Noisy Boot (raw=%b)   -> clean_key=%b (Still recovered 1!)",
                 raw_puf, clean_key);

        // 4. Security Check: Another chip with opposite secret (raw=001 -> key=0)
        enroll_mode = 1'b1;
        raw_puf     = 3'b001;
        #10;
        $display("4. Chip B Enroll (raw=%b)-> clean_key=%b, saved_helper=%b (Same helper, opposite key!)",
                 raw_puf, clean_key, helper_out);

        #10;
        $finish;
    end

endmodule

