`timescale 1ns / 1ps

module fir16_symmetric_q15 (
    input  wire               clk,
    input  wire               rst,
    input  wire               x_valid,
    input  wire signed [15:0] x_in,     // Q1.15
    output reg                y_valid,
    output reg  signed [15:0] y_out      // Q1.15
);

    // ============================================================
    // Q1.15 unique symmetric coefficients
    // From MATLAB Q1.15 quantization:
    // h0 = -42   / 32768 = -0.0012817383
    // h1 = -177  / 32768 = -0.0054016113
    // h2 = -406  / 32768 = -0.0123901367
    // h3 = -352  / 32768 = -0.0107421875
    // h4 = 669   / 32768 =  0.0204162598
    // h5 = 2961  / 32768 =  0.0903625488
    // h6 = 5846  / 32768 =  0.1784057617
    // h7 = 7885  / 32768 =  0.2406311035
    // ============================================================

    localparam signed [15:0] C0 = -16'sd42;
    localparam signed [15:0] C1 = -16'sd177;
    localparam signed [15:0] C2 = -16'sd406;
    localparam signed [15:0] C3 = -16'sd352;
    localparam signed [15:0] C4 =  16'sd669;
    localparam signed [15:0] C5 =  16'sd2961;
    localparam signed [15:0] C6 =  16'sd5846;
    localparam signed [15:0] C7 =  16'sd7885;

    // ============================================================
    // Delay line:
    // Stores x[n-1] ... x[n-15]
    // Current x[n] is x_in
    // ============================================================

    reg signed [15:0] x_d0,  x_d1,  x_d2,  x_d3,  x_d4;
    reg signed [15:0] x_d5,  x_d6,  x_d7,  x_d8,  x_d9;
    reg signed [15:0] x_d10, x_d11, x_d12, x_d13, x_d14;

    // ============================================================
    // Pipeline stage 1: pre-adder outputs
    // pair[i] = x[n-i] + x[n-(15-i)]
    // 16-bit + 16-bit -> 17-bit signed
    // ============================================================

    reg signed [16:0] pair0_r, pair1_r, pair2_r, pair3_r;
    reg signed [16:0] pair4_r, pair5_r, pair6_r, pair7_r;

    // ============================================================
    // Pipeline stage 2: multiplier outputs
    // 17-bit * 16-bit -> 33-bit signed
    // ============================================================

    reg signed [32:0] prod0_r, prod1_r, prod2_r, prod3_r;
    reg signed [32:0] prod4_r, prod5_r, prod6_r, prod7_r;

    // ============================================================
    // Pipeline stage 3: first adder-tree level
    // 33-bit + 33-bit -> 34-bit signed
    // ============================================================

    reg signed [33:0] sum10_r, sum11_r, sum12_r, sum13_r;

    // ============================================================
    // Pipeline stage 4: second adder-tree level
    // 34-bit + 34-bit -> 35-bit signed
    // ============================================================

    reg signed [34:0] sum20_r, sum21_r;

    // ============================================================
    // Final combinational add:
    // 35-bit + 35-bit -> 36-bit signed
    // ============================================================

    wire signed [35:0] sum3_w;
    assign sum3_w =
        $signed({sum20_r[34], sum20_r}) +
        $signed({sum21_r[34], sum21_r});

    // ============================================================
    // Valid pipeline
    // ============================================================

    reg v1, v2, v3, v4;

    // ============================================================
    // Saturation function:
    // Internal result has 30 fractional bits after multiplication.
    // Convert back to Q1.15 using arithmetic shift by 15.
    // Then saturate to signed 16-bit range.
    // ============================================================

    function signed [15:0] sat_q30_to_q15;
        input signed [35:0] val_in;
        reg   signed [20:0] shifted;
        begin
            shifted = val_in >>> 15;  // back to Q1.15 domain

            if (shifted > 21'sd32767)
                sat_q30_to_q15 = 16'sd32767;
            else if (shifted < -21'sd32768)
                sat_q30_to_q15 = -16'sd32768;
            else
                sat_q30_to_q15 = shifted[15:0];
        end
    endfunction

    // ============================================================
    // Main sequential block
    // ============================================================

    always @(posedge clk or posedge rst) begin
        if (rst) begin
            // Delay line reset
            x_d0  <= 16'sd0;  x_d1  <= 16'sd0;  x_d2  <= 16'sd0;  x_d3  <= 16'sd0;  x_d4  <= 16'sd0;
            x_d5  <= 16'sd0;  x_d6  <= 16'sd0;  x_d7  <= 16'sd0;  x_d8  <= 16'sd0;  x_d9  <= 16'sd0;
            x_d10 <= 16'sd0;  x_d11 <= 16'sd0;  x_d12 <= 16'sd0;  x_d13 <= 16'sd0;  x_d14 <= 16'sd0;

            // Pair stage reset
            pair0_r <= 17'sd0; pair1_r <= 17'sd0; pair2_r <= 17'sd0; pair3_r <= 17'sd0;
            pair4_r <= 17'sd0; pair5_r <= 17'sd0; pair6_r <= 17'sd0; pair7_r <= 17'sd0;

            // Product stage reset
            prod0_r <= 33'sd0; prod1_r <= 33'sd0; prod2_r <= 33'sd0; prod3_r <= 33'sd0;
            prod4_r <= 33'sd0; prod5_r <= 33'sd0; prod6_r <= 33'sd0; prod7_r <= 33'sd0;

            // Sum stage reset
            sum10_r <= 34'sd0; sum11_r <= 34'sd0; sum12_r <= 34'sd0; sum13_r <= 34'sd0;
            sum20_r <= 35'sd0; sum21_r <= 35'sd0;

            // Output reset
            y_out   <= 16'sd0;
            y_valid <= 1'b0;

            // Valid reset
            v1 <= 1'b0;
            v2 <= 1'b0;
            v3 <= 1'b0;
            v4 <= 1'b0;
        end
        else begin
            // ----------------------------------------------------
            // Valid pipeline
            // ----------------------------------------------------
            v1 <= x_valid;
            v2 <= v1;
            v3 <= v2;
            v4 <= v3;
            y_valid <= v4;

            // ----------------------------------------------------
            // Stage 1: symmetric pre-adders + shift register update
            // Uses current x_in and previous delay-line samples
            // ----------------------------------------------------
            if (x_valid) begin
                pair0_r <= $signed({x_in[15],  x_in})  + $signed({x_d14[15], x_d14});
                pair1_r <= $signed({x_d0[15],  x_d0})  + $signed({x_d13[15], x_d13});
                pair2_r <= $signed({x_d1[15],  x_d1})  + $signed({x_d12[15], x_d12});
                pair3_r <= $signed({x_d2[15],  x_d2})  + $signed({x_d11[15], x_d11});
                pair4_r <= $signed({x_d3[15],  x_d3})  + $signed({x_d10[15], x_d10});
                pair5_r <= $signed({x_d4[15],  x_d4})  + $signed({x_d9[15],  x_d9});
                pair6_r <= $signed({x_d5[15],  x_d5})  + $signed({x_d8[15],  x_d8});
                pair7_r <= $signed({x_d6[15],  x_d6})  + $signed({x_d7[15],  x_d7});

                // Shift register update
                x_d14 <= x_d13;
                x_d13 <= x_d12;
                x_d12 <= x_d11;
                x_d11 <= x_d10;
                x_d10 <= x_d9;
                x_d9  <= x_d8;
                x_d8  <= x_d7;
                x_d7  <= x_d6;
                x_d6  <= x_d5;
                x_d5  <= x_d4;
                x_d4  <= x_d3;
                x_d3  <= x_d2;
                x_d2  <= x_d1;
                x_d1  <= x_d0;
                x_d0  <= x_in;
            end

            // ----------------------------------------------------
            // Stage 2: multipliers
            // ----------------------------------------------------
            if (v1) begin
                prod0_r <= pair0_r * C0;
                prod1_r <= pair1_r * C1;
                prod2_r <= pair2_r * C2;
                prod3_r <= pair3_r * C3;
                prod4_r <= pair4_r * C4;
                prod5_r <= pair5_r * C5;
                prod6_r <= pair6_r * C6;
                prod7_r <= pair7_r * C7;
            end

            // ----------------------------------------------------
            // Stage 3: first adder-tree level
            // ----------------------------------------------------
            if (v2) begin
                sum10_r <= $signed({prod0_r[32], prod0_r}) + $signed({prod1_r[32], prod1_r});
                sum11_r <= $signed({prod2_r[32], prod2_r}) + $signed({prod3_r[32], prod3_r});
                sum12_r <= $signed({prod4_r[32], prod4_r}) + $signed({prod5_r[32], prod5_r});
                sum13_r <= $signed({prod6_r[32], prod6_r}) + $signed({prod7_r[32], prod7_r});
            end

            // ----------------------------------------------------
            // Stage 4: second adder-tree level
            // ----------------------------------------------------
            if (v3) begin
                sum20_r <= $signed({sum10_r[33], sum10_r}) + $signed({sum11_r[33], sum11_r});
                sum21_r <= $signed({sum12_r[33], sum12_r}) + $signed({sum13_r[33], sum13_r});
            end

            // ----------------------------------------------------
            // Stage 5: final sum + scaling + saturation
            // ----------------------------------------------------
            if (v4) begin
                y_out <= sat_q30_to_q15(sum3_w);
            end
        end
    end

endmodule