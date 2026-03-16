clc;
clear;
close all;

%% 1. Filter Specifications
Fs = 8000;              % Sampling frequency in Hz
Fc = 1000;              % Cutoff frequency in Hz
num_taps = 16;          % 16-tap FIR filter
N = num_taps - 1;       % FIR order for MATLAB fir1
Wn = Fc / (Fs/2);       % Normalized cutoff frequency

%% 2. Floating-Point FIR Design
h_float = fir1(N, Wn, 'low');

disp('Floating-point FIR coefficients:');
disp(h_float.');

%% 3. Fixed-Point Conversion: Q1.15
frac_bits_q15 = 15;
scale_q15 = 2^frac_bits_q15;

h_q15_int = round(h_float * scale_q15);   % Integer representation
h_q15 = h_q15_int / scale_q15;            % Quantized coefficients

%% 4. Fixed-Point Conversion: Q2.14
frac_bits_q214 = 14;
scale_q214 = 2^frac_bits_q214;

h_q214_int = round(h_float * scale_q214); % Integer representation
h_q214 = h_q214_int / scale_q214;         % Quantized coefficients

%% 5. Quantization Error
err_q15 = h_float - h_q15;
err_q214 = h_float - h_q214;

max_err_q15 = max(abs(err_q15));
max_err_q214 = max(abs(err_q214));

rms_err_q15 = sqrt(mean(err_q15.^2));
rms_err_q214 = sqrt(mean(err_q214.^2));

fprintf('\n=== Coefficient Quantization Error ===\n');
fprintf('Q1.15  : Max Error = %.10f, RMS Error = %.10f\n', max_err_q15, rms_err_q15);
fprintf('Q2.14  : Max Error = %.10f, RMS Error = %.10f\n', max_err_q214, rms_err_q214);

%% 6. Coefficient Comparison Table
tap_index = (0:N).';

T = table(tap_index, h_float(:), h_q15(:), err_q15(:), h_q214(:), err_q214(:), ...
    'VariableNames', {'Tap', 'FloatCoeff', 'Q15Coeff', 'Q15Error', 'Q214Coeff', 'Q214Error'});

disp('Coefficient Comparison Table:');
disp(T);

%% 7. Plot Coefficient Comparison
figure;
stem(0:N, h_float, 'LineWidth', 1.4);
hold on;
stem(0:N, h_q15, '--', 'LineWidth', 1.2);
stem(0:N, h_q214, ':', 'LineWidth', 1.2);
grid on;
xlabel('Tap Index');
ylabel('Coefficient Value');
title('Floating vs Fixed-Point FIR Coefficients');
legend('Floating-Point', 'Q1.15', 'Q2.14');

%% 8. Plot Coefficient Error
figure;
subplot(2,1,1);
stem(0:N, err_q15, 'filled');
grid on;
xlabel('Tap Index');
ylabel('Error');
title('Coefficient Quantization Error (Q1.15)');

subplot(2,1,2);
stem(0:N, err_q214, 'filled');
grid on;
xlabel('Tap Index');
ylabel('Error');
title('Coefficient Quantization Error (Q2.14)');

%% 9. Frequency Response Comparison
[H_float, f_resp] = freqz(h_float, 1, 1024, Fs);
[H_q15, ~] = freqz(h_q15, 1, 1024, Fs);
[H_q214, ~] = freqz(h_q214, 1, 1024, Fs);

figure;
plot(f_resp, 20*log10(abs(H_float) + eps), 'LineWidth', 1.5);
hold on;
plot(f_resp, 20*log10(abs(H_q15) + eps), '--', 'LineWidth', 1.3);
plot(f_resp, 20*log10(abs(H_q214) + eps), ':', 'LineWidth', 1.3);
grid on;
xlabel('Frequency (Hz)');
ylabel('Magnitude (dB)');
title('Frequency Response Comparison');
legend('Floating-Point', 'Q1.15', 'Q2.14');
xlim([0 Fs/2]);

%% 10. Magnitude Response Error
mag_err_q15 = abs(abs(H_float) - abs(H_q15));
mag_err_q214 = abs(abs(H_float) - abs(H_q214));

fprintf('\n=== Frequency Response Magnitude Error ===\n');
fprintf('Q1.15  : Max Magnitude Error = %.10f\n', max(mag_err_q15));
fprintf('Q2.14  : Max Magnitude Error = %.10f\n', max(mag_err_q214));

figure;
plot(f_resp, mag_err_q15, 'LineWidth', 1.4);
hold on;
plot(f_resp, mag_err_q214, 'LineWidth', 1.4);
grid on;
xlabel('Frequency (Hz)');
ylabel('Magnitude Error');
title('Magnitude Response Error');
legend('Q1.15 Error', 'Q2.14 Error');
xlim([0 Fs/2]);

%% 11. Create Input Signal: 2 Sines + Noise
t = 0:1/Fs:0.02;        % 20 ms duration

f1 = 300;               % Low-frequency sine (should pass)
f2 = 2000;              % High-frequency sine (should be attenuated)

x1 = 1.0 * sin(2*pi*f1*t);
x2 = 0.6 * sin(2*pi*f2*t);
noise = 0.25 * randn(size(t));

x = x1 + x2 + noise;

%% 12. Apply Filters
y_float = filter(h_float, 1, x);
y_q15   = filter(h_q15,   1, x);
y_q214  = filter(h_q214,  1, x);

%% 13. Output Comparison
figure;
plot(t, y_float, 'LineWidth', 1.5);
hold on;
plot(t, y_q15, '--', 'LineWidth', 1.3);
plot(t, y_q214, ':', 'LineWidth', 1.3);
grid on;
xlabel('Time (s)');
ylabel('Amplitude');
title('Filtered Output Comparison');
legend('Floating-Point', 'Q1.15', 'Q2.14');

%% 14. Output Error Signals
out_err_q15 = y_float - y_q15;
out_err_q214 = y_float - y_q214;

max_out_err_q15 = max(abs(out_err_q15));
max_out_err_q214 = max(abs(out_err_q214));

rms_out_err_q15 = sqrt(mean(out_err_q15.^2));
rms_out_err_q214 = sqrt(mean(out_err_q214.^2));

fprintf('\n=== Output Signal Error ===\n');
fprintf('Q1.15  : Max Output Error = %.10f, RMS Output Error = %.10f\n', max_out_err_q15, rms_out_err_q15);
fprintf('Q2.14  : Max Output Error = %.10f, RMS Output Error = %.10f\n', max_out_err_q214, rms_out_err_q214);

figure;
subplot(2,1,1);
plot(t, out_err_q15, 'LineWidth', 1.3);
grid on;
xlabel('Time (s)');
ylabel('Error');
title('Output Error: Floating - Q1.15');

subplot(2,1,2);
plot(t, out_err_q214, 'LineWidth', 1.3);
grid on;
xlabel('Time (s)');
ylabel('Error');
title('Output Error: Floating - Q2.14');

%% 15. Spectrum Comparison of Outputs
L = length(x);
f_spec = (-L/2:L/2-1) * (Fs/L);

Y_float_spec = fftshift(abs(fft(y_float)));
Y_q15_spec   = fftshift(abs(fft(y_q15)));
Y_q214_spec  = fftshift(abs(fft(y_q214)));

figure;
plot(f_spec, Y_float_spec, 'LineWidth', 1.5);
hold on;
plot(f_spec, Y_q15_spec, '--', 'LineWidth', 1.3);
plot(f_spec, Y_q214_spec, ':', 'LineWidth', 1.3);
grid on;
xlabel('Frequency (Hz)');
ylabel('Magnitude');
title('Spectrum of Filtered Outputs');
legend('Floating-Point', 'Q1.15', 'Q2.14');
xlim([-Fs/2 Fs/2]);

%% 16. Final Summary Print
fprintf('\n=== Final Summary ===\n');
if rms_err_q15 < rms_err_q214
    fprintf('Q1.15 has lower coefficient quantization error than Q2.14.\n');
else
    fprintf('Q2.14 has lower coefficient quantization error than Q1.15.\n');
end

if rms_out_err_q15 < rms_out_err_q214
    fprintf('Q1.15 gives output closer to floating-point output than Q2.14.\n');
else
    fprintf('Q2.14 gives output closer to floating-point output than Q1.15.\n');
end