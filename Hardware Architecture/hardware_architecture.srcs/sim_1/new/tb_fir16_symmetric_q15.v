`timescale 1ns / 1ps

module tb_fir16_symmetric_q15;

    reg clk;
    reg rst;
    reg x_valid;
    reg signed [15:0] x_in;
    wire y_valid;
    wire signed [15:0] y_out;

    // DUT
    fir16_symmetric_q15 dut (
        .clk    (clk),
        .rst    (rst),
        .x_valid(x_valid),
        .x_in   (x_in),
        .y_valid(y_valid),
        .y_out  (y_out)
    );

    // Clock: 100 MHz
    initial begin
        clk = 1'b0;
        forever #5 clk = ~clk;
    end

    // ------------------------------------------------------------
    // Full 16-tap Q1.15 coefficient set for impulse checking
    // Mirror of the 8 unique coefficients
    // ------------------------------------------------------------
    reg signed [15:0] coeff [0:15];
    reg signed [15:0] expected [0:15];

    integer i;
    integer out_idx;
    integer errors;
    reg signed [31:0] mult_tmp;

    localparam signed [15:0] IMPULSE = 16'sh7FFF;  // ~ +1.0 in Q1.15

    // ------------------------------------------------------------
    // Stimulus task
    // ------------------------------------------------------------
    task send_sample;
        input signed [15:0] sample;
        begin
            @(negedge clk);
            x_valid = 1'b1;
            x_in    = sample;
        end
    endtask

    initial begin
        // Init coefficient table
        coeff[0]  = -16'sd42;
        coeff[1]  = -16'sd177;
        coeff[2]  = -16'sd406;
        coeff[3]  = -16'sd352;
        coeff[4]  =  16'sd669;
        coeff[5]  =  16'sd2961;
        coeff[6]  =  16'sd5846;
        coeff[7]  =  16'sd7885;
        coeff[8]  =  16'sd7885;
        coeff[9]  =  16'sd5846;
        coeff[10] =  16'sd2961;
        coeff[11] =  16'sd669;
        coeff[12] = -16'sd352;
        coeff[13] = -16'sd406;
        coeff[14] = -16'sd177;
        coeff[15] = -16'sd42;

        // Expected impulse response
        for (i = 0; i < 16; i = i + 1) begin
            mult_tmp    = coeff[i] * IMPULSE;
            expected[i] = mult_tmp >>> 15;
        end

        // Reset
        rst     = 1'b1;
        x_valid = 1'b0;
        x_in    = 16'sd0;
        out_idx = 0;
        errors  = 0;

        repeat (5) @(posedge clk);
        rst = 1'b0;

        // --------------------------------------------------------
        // Apply one impulse sample, then zeros
        // Keep x_valid high so pipeline continues normally
        // --------------------------------------------------------
        send_sample(IMPULSE);   // impulse
        for (i = 0; i < 25; i = i + 1)
            send_sample(16'sd0);

        @(negedge clk);
        x_valid = 1'b0;
        x_in    = 16'sd0;

        repeat (20) @(posedge clk);

        $display("--------------------------------------------------");
        $display("Impulse-response test finished.");
        $display("Outputs checked = %0d", out_idx);
        $display("Errors          = %0d", errors);
        if (errors == 0)
            $display("RESULT: PASS");
        else
            $display("RESULT: FAIL");
        $display("--------------------------------------------------");

        $finish;
    end

    // ------------------------------------------------------------
    // Output checking
    // ------------------------------------------------------------
    always @(posedge clk) begin
        if (y_valid) begin
            if (out_idx < 16) begin
                $display("y[%0d] = %0d, expected = %0d", out_idx, y_out, expected[out_idx]);

                if (y_out !== expected[out_idx]) begin
                    $display("ERROR at output %0d", out_idx);
                    errors = errors + 1;
                end

                out_idx = out_idx + 1;
            end
        end
    end

endmodule