`timescale 1ns/1ps

module rot_apb_wrapper #(
    parameter [15:0] WINDOW_CYCLES = 16'd100
) (
    input  wire        pclk,     // APB bus clock
    input  wire        presetn,  // APB active-low reset
    input  wire        psel,     // Peripheral select
    input  wire        penable,  // APB access phase enable
    input  wire        pwrite,   // 1 = CPU Write, 0 = CPU Read
    input  wire [7:0]  paddr,    // Register byte address offset
    input  wire [31:0] pwdata,   // 32-bit write data from CPU
    output reg  [31:0] prdata,   // 32-bit read data back to CPU
    output wire        pready    // Always ready (0 wait states)
);

    assign pready = 1'b1;

    // An APB write completes when psel, penable, and pwrite are all high
    wire apb_write = psel && penable && pwrite;

    // Single-cycle control strobes decoded from CTRL register (0x00)
    wire start_pulse   = apb_write && (paddr == 8'h00) && pwdata[0];
    wire lock_pulse    = apb_write && (paddr == 8'h00) && pwdata[2];
    wire zeroize_pulse = apb_write && (paddr == 8'h00) && pwdata[3];

    // Configuration registers written by RISC-V firmware
    reg        enroll_mode_reg;
    reg [11:0] helper_in_reg;

    always @(posedge pclk or negedge presetn) begin
        if (!presetn) begin
            enroll_mode_reg <= 1'b0;
            helper_in_reg   <= 12'd0;
        end else if (apb_write) begin
            case (paddr)
                8'h00: enroll_mode_reg <= pwdata[1];
                8'h08: helper_in_reg   <= pwdata[11:0];
                default: ;
            endcase
        end
    end

    wire [11:0] helper_out;
    wire [3:0]  key_out;
    wire        vault_locked;
    wire        vault_done;

    // Instantiate Layers 1-3 inside the bus wrapper
    rot_vault #(
        .WINDOW_CYCLES(WINDOW_CYCLES)
    ) u_vault (
        .clk          (pclk),
        .rst_n        (presetn),
        .start        (start_pulse),
        .enroll_mode  (enroll_mode_reg),
        .lock_vault   (lock_pulse),
        .zeroize      (zeroize_pulse),
        .helper_in    (helper_in_reg),
        .helper_out   (helper_out),
        .key_out      (key_out),
        .vault_locked (vault_locked),
        .done         (vault_done)
    );

    // APB Read multiplexer
    always @(*) begin
        prdata = 32'd0;
        if (psel && !pwrite) begin
            case (paddr)
                8'h04: prdata = {30'd0, vault_locked, vault_done};
                8'h08: prdata = {20'd0, helper_in_reg};
                8'h0C: prdata = {20'd0, helper_out};
                8'h10: prdata = {28'd0, key_out};
                default: prdata = 32'd0;
            endcase
        end
    end

endmodule

