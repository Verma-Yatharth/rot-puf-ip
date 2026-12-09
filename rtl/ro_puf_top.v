`timescale 1ns/1ps

module ro_puf_top #(
    parameter [15:0] WINDOW_CYCLES = 16'd100
) (
    input  wire       clk,
    input  wire       rst_n,
    input  wire       start,
    input  wire [3:0] challenge,
    output wire       response_bit,
    output wire       done
);

    // Bank A: 4 ring oscillators with slightly different speeds
    wire [3:0] bank_a;
    ring_oscillator #(.DELAY(2)) ro_a0 (.enable(rst_n), .ro_out(bank_a[0]));
    ring_oscillator #(.DELAY(4)) ro_a1 (.enable(rst_n), .ro_out(bank_a[1]));
    ring_oscillator #(.DELAY(3)) ro_a2 (.enable(rst_n), .ro_out(bank_a[2]));
    ring_oscillator #(.DELAY(5)) ro_a3 (.enable(rst_n), .ro_out(bank_a[3]));

    // Bank B: 4 ring oscillators with slightly different speeds
    wire [3:0] bank_b;
    ring_oscillator #(.DELAY(3)) ro_b0 (.enable(rst_n), .ro_out(bank_b[0]));
    ring_oscillator #(.DELAY(2)) ro_b1 (.enable(rst_n), .ro_out(bank_b[1]));
    ring_oscillator #(.DELAY(5)) ro_b2 (.enable(rst_n), .ro_out(bank_b[2]));
    ring_oscillator #(.DELAY(3)) ro_b3 (.enable(rst_n), .ro_out(bank_b[3]));

    // Two 4-to-1 Multiplexers: challenge bits pick 1 oscillator from each bank
    wire selected_ro_a = bank_a[challenge[1:0]];
    wire selected_ro_b = bank_b[challenge[3:2]];

    // Plug in the counter + comparator core you built earlier
    ro_puf_core #(
        .WINDOW_CYCLES(WINDOW_CYCLES)
    ) u_core (
        .clk          (clk),
        .rst_n        (rst_n),
        .start        (start),
        .ro_a         (selected_ro_a),
        .ro_b         (selected_ro_b),
        .response_bit (response_bit),
        .done         (done)
    );

endmodule
