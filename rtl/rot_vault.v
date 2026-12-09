`timescale 1ns/1ps

module rot_vault #(
    parameter [15:0] WINDOW_CYCLES = 16'd100
) (
    input  wire        clk,
    input  wire        rst_n,
    input  wire        start,        // Pulse high to generate/reconstruct 4-bit key
    input  wire        enroll_mode,  // 1 = Factory Enroll, 0 = Boot Reconstruct
    input  wire        lock_vault,   // Sticky lock: hides key_out until reset
    input  wire        zeroize,      // Tamper wipe: clears internal secret_key
    input  wire [11:0] helper_in,    // Saved 12-bit helper data (4 groups of 3 bits)
    output reg  [11:0] helper_out,   // Generated 12-bit helper data
    output wire [3:0]  key_out,      // Key output (0000 when locked)
    output reg         vault_locked, // 1 = vault is locked
    output reg         done          // 1 = 4-bit key is ready
);

    localparam V_IDLE      = 2'd0;
    localparam V_LAUNCH    = 2'd1;
    localparam V_WAIT      = 2'd2;
    localparam V_STABILIZE = 2'd3;

    reg [1:0] state;
    reg [3:0] chal_idx;    // Counts 0..11 across 12 PUF challenges
    reg [1:0] bit_pos;     // Counts 0..2 (3 raw bits per key bit)
    reg [1:0] key_idx;     // Counts 0..3 (4 final key bits)
    reg [2:0] raw_buf;     // Holds 3 raw PUF bits for the current key bit
    reg [3:0] secret_key;  // Protected internal key register

    reg       puf_start;
    wire      puf_resp;
    wire      puf_done;

    // Layer 1: Ring Oscillator PUF
    ro_puf_top #(
        .WINDOW_CYCLES(WINDOW_CYCLES)
    ) u_puf (
        .clk          (clk),
        .rst_n        (rst_n),
        .start        (puf_start),
        .challenge    (chal_idx),
        .response_bit (puf_resp),
        .done         (puf_done)
    );

    // Select the 3-bit helper slice matching the current key bit
    reg [2:0] cur_helper_in;
    always @(*) begin
        case (key_idx)
            2'd0: cur_helper_in = helper_in[2:0];
            2'd1: cur_helper_in = helper_in[5:3];
            2'd2: cur_helper_in = helper_in[8:6];
            2'd3: cur_helper_in = helper_in[11:9];
        endcase
    end

    wire [2:0] stab_helper_out;
    wire       stab_clean_key;

    // Layer 2: Fuzzy Extractor / Stabilizer
    puf_stabilizer u_stab (
        .enroll_mode (enroll_mode),
        .raw_puf     (raw_buf),
        .helper_in   (cur_helper_in),
        .helper_out  (stab_helper_out),
        .clean_key   (stab_clean_key)
    );

    // Security gate: force external key_out to 0 once vault is locked
    assign key_out = vault_locked ? 4'b0000 : secret_key;

    // Layer 3: Vault Controller FSM + Security Controls
    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            state        <= V_IDLE;
            chal_idx     <= 4'd0;
            bit_pos      <= 2'd0;
            key_idx      <= 2'd0;
            raw_buf      <= 3'b000;
            secret_key   <= 4'b0000;
            helper_out   <= 12'd0;
            puf_start    <= 1'b0;
            vault_locked <= 1'b0;
            done         <= 1'b0;
        end else if (zeroize) begin
            // Immediate tamper wipe
            secret_key <= 4'b0000;
            raw_buf    <= 3'b000;
            puf_start  <= 1'b0;
            done       <= 1'b0;
            state      <= V_IDLE;
        end else begin
            if (lock_vault)
                vault_locked <= 1'b1;

            case (state)
                V_IDLE: begin
                    puf_start <= 1'b0;
                    if (start && !vault_locked && !lock_vault) begin
                        chal_idx  <= 4'd0;
                        bit_pos   <= 2'd0;
                        key_idx   <= 2'd0;
                        done      <= 1'b0;
                        puf_start <= 1'b1;
                        state     <= V_LAUNCH;
                    end
                end

                V_LAUNCH: begin
                    // Drop puf_start after 1 cycle so Layer 1 runs once
                    puf_start <= 1'b0;
                    state     <= V_WAIT;
                end

                V_WAIT: begin
                    if (puf_done) begin
                        raw_buf[bit_pos] <= puf_resp;
                        if (bit_pos == 2'd2) begin
                            state <= V_STABILIZE;
                        end else begin
                            bit_pos   <= bit_pos + 2'd1;
                            chal_idx  <= chal_idx + 4'd1;
                            puf_start <= 1'b1;
                            state     <= V_LAUNCH;
                        end
                    end
                end

                V_STABILIZE: begin
                    secret_key[key_idx] <= stab_clean_key;
                    if (enroll_mode) begin
                        case (key_idx)
                            2'd0: helper_out[2:0]  <= stab_helper_out;
                            2'd1: helper_out[5:3]  <= stab_helper_out;
                            2'd2: helper_out[8:6]  <= stab_helper_out;
                            2'd3: helper_out[11:9] <= stab_helper_out;
                        endcase
                    end

                    if (key_idx == 2'd3) begin
                        done  <= 1'b1;
                        state <= V_IDLE;
                    end else begin
                        key_idx   <= key_idx + 2'd1;
                        bit_pos   <= 2'd0;
                        chal_idx  <= chal_idx + 4'd1;
                        puf_start <= 1'b1;
                        state     <= V_LAUNCH;
                    end
                end
            endcase
        end
    end

endmodule
