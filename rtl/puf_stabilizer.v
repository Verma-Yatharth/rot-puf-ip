`timescale 1ns/1ps

module puf_stabilizer (
    input  wire       enroll_mode, // 1 = Factory Enrollment, 0 = Boot Reconstruction
    input  wire [2:0] raw_puf,     // 3 raw bits measured from the PUF
    input  wire [2:0] helper_in,   // Saved helper data (used during Reconstruction)
    output wire [2:0] helper_out,  // Generated helper data (saved during Enrollment)
    output wire       clean_key    // Stable, error-corrected secret key bit
);

    // Majority voter: outputs 1 if at least two of the 3 bits are 1
    wire enroll_majority = (raw_puf[0] & raw_puf[1]) |
                           (raw_puf[1] & raw_puf[2]) |
                           (raw_puf[0] & raw_puf[2]);

    // During Reconstruction, XOR raw PUF bits with saved helper data to align them
    wire [2:0] aligned_bits = raw_puf ^ helper_in;

    wire recon_majority = (aligned_bits[0] & aligned_bits[1]) |
                          (aligned_bits[1] & aligned_bits[2]) |
                          (aligned_bits[0] & aligned_bits[2]);

    // Output the clean key bit and public helper mask
    assign clean_key  = enroll_mode ? enroll_majority : recon_majority;
    assign helper_out = raw_puf ^ {3{enroll_majority}};

endmodule
