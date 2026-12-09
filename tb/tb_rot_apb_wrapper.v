`timescale 1ns/1ps

module tb_rot_apb_wrapper;

    reg         pclk    = 1'b0;
    reg         presetn = 1'b0;
    reg         psel    = 1'b0;
    reg         penable = 1'b0;
    reg         pwrite  = 1'b0;
    reg  [7:0]  paddr   = 8'h00;
    reg  [31:0] pwdata  = 32'd0;
    wire [31:0] prdata;
    wire        pready;

    reg  [31:0] status;
    reg  [31:0] key_val;
    reg  [31:0] saved_helper;

    rot_apb_wrapper #(
        .WINDOW_CYCLES(16'd100)
    ) dut (
        .pclk    (pclk),
        .presetn (presetn),
        .psel    (psel),
        .penable (penable),
        .pwrite  (pwrite),
        .paddr   (paddr),
        .pwdata  (pwdata),
        .prdata  (prdata),
        .pready  (pready)
    );

    always #5 pclk = ~pclk;

    // Simulates a RISC-V CPU store instruction to an MMIO register
    task apb_write;
        input [7:0]  addr;
        input [31:0] data;
        begin
            @(negedge pclk);
            psel    = 1'b1;
            penable = 1'b0;
            pwrite  = 1'b1;
            paddr   = addr;
            pwdata  = data;
            @(negedge pclk);
            penable = 1'b1;
            @(negedge pclk);
            psel    = 1'b0;
            penable = 1'b0;
            pwrite  = 1'b0;
        end
    endtask

    // Simulates a RISC-V CPU load instruction from an MMIO register
    task apb_read;
        input  [7:0]  addr;
        output [31:0] data;
        begin
            @(negedge pclk);
            psel    = 1'b1;
            penable = 1'b0;
            pwrite  = 1'b0;
            paddr   = addr;
            @(negedge pclk);
            penable = 1'b1;
            @(posedge pclk);
            #1;
            data    = prdata;
            @(negedge pclk);
            psel    = 1'b0;
            penable = 1'b0;
        end
    endtask

    initial begin
        #20;
        presetn = 1'b1;
        #20;

        // 1. CPU triggers Factory Enrollment (ENROLL=1, START=1 -> 0x3)
        apb_write(8'h00, 32'h0000_0003);
        status = 32'd0;
        while ((status & 32'h1) == 0)
            apb_read(8'h04, status);

        apb_read(8'h10, key_val);
        apb_read(8'h0C, saved_helper);
        $display("1. CPU Enroll      -> KEY_OUT=0x%0h, HELPER_OUT=0x%03h",
                 key_val, saved_helper);

        // 2. CPU loads saved helper into HELPER_IN and triggers Reconstruction (START=1 -> 0x1)
        apb_write(8'h08, saved_helper);
        apb_write(8'h00, 32'h0000_0001);
        status = 32'd0;
        while ((status & 32'h1) == 0)
            apb_read(8'h04, status);

        apb_read(8'h10, key_val);
        $display("2. CPU Reconstruct -> KEY_OUT=0x%0h [Recovered over APB]",
                 key_val);

        // 3. CPU locks the vault (LOCK=1 -> 0x4) and tries reading KEY_OUT
        apb_write(8'h00, 32'h0000_0004);
        apb_read(8'h04, status);
        apb_read(8'h10, key_val);
        $display("3. CPU Lock        -> STATUS=0x%0h, KEY_OUT=0x%0h [Read blocked]",
                 status, key_val);

        // 4. CPU triggers Emergency Zeroize (ZEROIZE=1 -> 0x8)
        apb_write(8'h00, 32'h0000_0008);
        apb_read(8'h04, status);
        $display("4. CPU Zeroize     -> STATUS=0x%0h, internal_key=%b",
                 status, dut.u_vault.secret_key);

        #20;
        $finish;
    end

endmodule
