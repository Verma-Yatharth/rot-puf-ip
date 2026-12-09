`timescale 1ns/1ps

module ro_puf_core #(
    parameter [15:0] WINDOW_CYCLES = 16'd100
) (
    input  wire clk,
    input  wire rst_n,
    input  wire start,
    input  wire ro_a,
    input  wire ro_b,
    output reg  response_bit,
    output reg  done
);

    localparam S_IDLE    = 3'd0;
    localparam S_CLEAR   = 3'd1;
    localparam S_COUNT   = 3'd2;
    localparam S_SETTLE  = 3'd3;
    localparam S_COMPARE = 3'd4;

    reg [2:0]  state;
    reg [15:0] timer;
    reg        en;
    reg        clear_cnt;

    reg [15:0] cnt_a;
    reg [15:0] cnt_b;

    wire cnt_rst = (~rst_n) | clear_cnt;

    always @(posedge ro_a or posedge cnt_rst) begin
        if (cnt_rst)
            cnt_a <= 16'd0;
        else if (en)
            cnt_a <= cnt_a + 16'd1;
    end

    always @(posedge ro_b or posedge cnt_rst) begin
        if (cnt_rst)
            cnt_b <= 16'd0;
        else if (en)
            cnt_b <= cnt_b + 16'd1;
    end

    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            state        <= S_IDLE;
            timer        <= 16'd0;
            en           <= 1'b0;
            clear_cnt    <= 1'b0;
            response_bit <= 1'b0;
            done         <= 1'b0;
        end else begin
            case (state)
                S_IDLE: begin
                    en        <= 1'b0;
                    clear_cnt <= 1'b0;
                    if (start) begin
                        done      <= 1'b0;
                        clear_cnt <= 1'b1;
                        timer     <= 16'd0;
                        state     <= S_CLEAR;
                    end
                end

                S_CLEAR: begin
                    clear_cnt <= 1'b0;
                    en        <= 1'b1;
                    state     <= S_COUNT;
                end

                S_COUNT: begin
                    if (timer == WINDOW_CYCLES - 16'd1) begin
                        en    <= 1'b0;
                        state <= S_SETTLE;
                    end else begin
                        timer <= timer + 16'd1;
                    end
                end

                S_SETTLE: begin
                    state <= S_COMPARE;
                end

                S_COMPARE: begin
                    response_bit <= (cnt_a > cnt_b) ? 1'b1 : 1'b0;
                    done         <= 1'b1;
                    state        <= S_IDLE;
                end

                default: begin
                    state <= S_IDLE;
                end
            endcase
        end
    end

endmodule
