`timescale 1ns/1ps

module ring_oscillator #(
    parameter integer DELAY = 2
) (
    input  wire enable,
    output wire ro_out
);

    (* keep = "true" *) wire w0;
    (* keep = "true" *) wire w1;
    (* keep = "true" *) wire w2;
    (* keep = "true" *) wire w3;

    // AND gate stops the loop when enable is 0
    assign w0 = enable & w3;

    // Odd chain of 3 NOT gates creates continuous oscillation
    assign #(DELAY) w1 = ~w0;
    assign #(DELAY) w2 = ~w1;
    assign #(DELAY) w3 = ~w2;

    assign ro_out = w3;

endmodule
