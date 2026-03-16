clc;
clear;
close all;

%% 1. Filter Specifications
Fs = 8000;              % Sampling frequency in Hz
Fc = 1000;              % Cutoff frequency in Hz
num_taps = 16;          % 16-tap FIR filter
N = num_taps - 1;       % FIR order for MATLAB fir1
Wn = Fc / (Fs/2);       % Normalized cutoff frequency

%% 2. Design Floating-Point FIR Low-Pass Filter
h = fir1(N, Wn, 'low');

disp('Floating-point FIR coefficients:');
disp(h.');

%% 3. Plot Filter Coefficients
figure;
stem(0:N, h, 'filled');
grid on;
xlabel('Tap Index');
ylabel('Coefficient Value');
title('16-Tap FIR Low-Pass Filter Coefficients');

%% 4. Frequency Response
figure;
freqz(h, 1, 1024, Fs);
title('Frequency Response of 16-Tap FIR Low-Pass Filter');

%% 5. Create Input Signal: 2 Sines + Noise
t = 0:1/Fs:0.02;        % 20 ms duration

f1 = 300;               % Low-frequency sine (should pass)
f2 = 2000;              % High-frequency sine (should be attenuated)

x1 = 1.0 * sin(2*pi*f1*t);
x2 = 0.6 * sin(2*pi*f2*t);
noise = 0.25 * randn(size(t));

x = x1 + x2 + noise;    % Final noisy input signal

%% Plot x1, x2, noise, and final x in subplots
figure;

subplot(4,1,1);
plot(t, x1, 'LineWidth', 1.2);
grid on;
xlabel('Time (s)');
ylabel('Amplitude');
title('x1 = Low-frequency sine (300 Hz)');

subplot(4,1,2);
plot(t, x2, 'LineWidth', 1.2);
grid on;
xlabel('Time (s)');
ylabel('Amplitude');
title('x2 = High-frequency sine (2000 Hz)');

subplot(4,1,3);
plot(t, noise, 'LineWidth', 1.2);
grid on;
xlabel('Time (s)');
ylabel('Amplitude');
title('Noise');

subplot(4,1,4);
plot(t, x, 'LineWidth', 1.2);
grid on;
xlabel('Time (s)');
ylabel('Amplitude');
title('x = x1 + x2 + noise');

%% 6. Apply FIR Filter
y = filter(h, 1, x);

%% 7. Plot Input vs Output
figure;
plot(t, x, 'LineWidth', 1);
hold on;
plot(t, y, 'LineWidth', 1.5);
grid on;
xlabel('Time (s)');
ylabel('Amplitude');
title('Input vs Filtered Output');
legend('Input Signal', 'Filtered Output');

%% 8. Plot Expected vs Output
figure;
plot(t, x1);
hold on;
plot(t, y);
grid on;
xlabel('Time (s)');
ylabel('Amplitude');
title('Expected vs Filtered Output');
legend('Expected Signal', 'Filtered Output');

%% 9. Spectrum Comparison
L = length(x);
f = (-L/2:L/2-1)*(Fs/L);

X = fftshift(abs(fft(x)));
Y = fftshift(abs(fft(y)));

figure;
plot(f, X, 'LineWidth', 1);
hold on;
plot(f, Y, 'LineWidth', 1.5);
grid on;
xlabel('Frequency (Hz)');
ylabel('Magnitude');
title('Spectrum of Input and Output');
legend('Input Spectrum', 'Output Spectrum');
xlim([-4000 4000]);