# Signal Processing Hardware  
## MATLAB-to-RTL implementation of a 16-tap symmetric FIR low-pass filter

This repository captures the full path from **DSP algorithm design in MATLAB** to a **fixed-point, synthesizable Verilog implementation** in Vivado.

The project was built around a simple but realistic workflow used in DSP hardware design:

1. design a floating-point FIR filter in MATLAB,  
2. quantize the coefficients to fixed-point,  
3. study the effect of quantization on performance,  
4. implement the fixed-point filter in RTL,  
5. verify it in simulation, and  
6. synthesize it for FPGA.

---

## What is in this repo

This repo contains three main parts:

- **Algorithm Design**  
  MATLAB scripts for floating-point FIR design, noisy test-signal generation, and fixed-point analysis.

- **Hardware Architecture**  
  Verilog RTL, testbench, Vivado project files, simulation files, constraints, synthesis, and implementation reports.

- **Output Screenshots**  
  Plots and screenshots showing filter coefficients, frequency response, quantization error, simulation results, schematic, timing summary, and power summary.

The repo is intended to stand on its own through source files, generated plots, and Vivado outputs.

---

## Problem being solved

A 16-tap FIR low-pass filter is designed to:

- pass the **300 Hz** component,
- attenuate the **2000 Hz** component,
- reduce additive random noise.

The test signal used in MATLAB is:

```text
x[n] = x1[n] + x2[n] + v[n]
```

where:

- `x1[n]` is a 300 Hz sinusoid,
- `x2[n]` is a 2000 Hz sinusoid,
- `v[n]` is additive white noise.

---

## Design specifications

| Parameter | Value |
|---|---:|
| Filter type | FIR low-pass |
| Number of taps | 16 |
| FIR order | 15 |
| Sampling frequency | 8000 Hz |
| Cutoff frequency | 1000 Hz |
| Normalized cutoff | 0.25 |
| Desired tone | 300 Hz |
| Undesired tone | 2000 Hz |
| Signal duration | 20 ms |
| Fixed-point implementation | Q1.15 |

---

## MATLAB flow

### 1) Floating-point design
File: `Algorithm Design/fir_float_design.m`

This script:

- designs the FIR filter using `fir1`,
- plots the 16 coefficients,
- plots the frequency response using `freqz`,
- generates the noisy input signal,
- filters the signal,
- compares input vs. output in time domain,
- compares the spectra of input and output.

Design call used in the script:

```matlab
h = fir1(N, Wn, 'low');
```

The resulting coefficient sequence is symmetric, which makes the filter **linear phase**.

### 2) Fixed-point analysis
File: `Algorithm Design/fir_fixed_point_analysis.m`

This script compares the floating-point design with two coefficient quantizations:

- **Q1.15**
- **Q2.14**

It computes:

- per-tap coefficient error,
- max and RMS coefficient quantization error,
- frequency-response deviation,
- output-signal deviation relative to floating-point output.

---

## Key MATLAB results

### Coefficient quantization error

| Format | Max error | RMS error |
|---|---:|---:|
| Q1.15 | 0.0000151612 | 0.0000086985 |
| Q2.14 | 0.0000262581 | 0.0000190389 |

### Maximum magnitude-response error

| Format | Max magnitude error |
|---|---:|
| Q1.15 | 0.0000696621 |
| Q2.14 | 0.0001764077 |

### Output-signal error versus floating-point output

| Format | Max output error | RMS output error |
|---|---:|---:|
| Q1.15 | 0.0000723537 | 0.0000338056 |
| Q2.14 | 0.0000743843 | 0.0000297926 |

### Takeaway

- **Q1.15** gives the smaller coefficient error and smaller frequency-response error.
- **Q2.14** gives a slightly smaller RMS output error for the particular noisy test vector used in the script.
- Both fixed-point versions stay very close to the floating-point reference.

---

## RTL architecture

### Top module
`Hardware Architecture/hardware_architecture.srcs/sources_1/new/fir16_symmetric_q15.v`

The RTL implements a **16-tap symmetric FIR filter in Q1.15**.

### Architecture choices used in the code

The implementation is not a naive 16-multiplier direct form. It uses the symmetry of the FIR coefficients:

- `h[k] = h[15-k]`

Because of that, the design uses:

- **8 pre-adders** for symmetric input sample pairs,
- **8 multipliers** for the 8 unique coefficients,
- a **pipelined adder tree**,
- final **scaling and saturation** back to 16-bit Q1.15 output.

### Unique Q1.15 coefficients used in hardware

| Coefficient | Integer value | Q1.15 value |
|---|---:|---:|
| C0 | -42 | -0.0012817383 |
| C1 | -177 | -0.0054016113 |
| C2 | -406 | -0.0123901367 |
| C3 | -352 | -0.0107421875 |
| C4 | 669 | 0.0204162598 |
| C5 | 2961 | 0.0903625488 |
| C6 | 5846 | 0.1784057617 |
| C7 | 7885 | 0.2406311035 |

### Pipeline structure

The code is organized into these stages:

1. **delay-line update + symmetric pre-adders**  
2. **8 multipliers**  
3. **first adder-tree stage**  
4. **second adder-tree stage**  
5. **final sum + Q-format scaling + saturation**

A valid pipeline (`v1` to `v4`) is used so the output is accompanied by `y_valid`.

---

## Verification

### Testbench
`Hardware Architecture/hardware_architecture.srcs/sim_1/new/tb_fir16_symmetric_q15.v`

The testbench performs an **impulse-response check**:

- applies one Q1.15 impulse sample (`0x7FFF`),
- pushes zeros afterward,
- computes the expected output sequence internally,
- compares each valid hardware output against the expected result,
- reports PASS/FAIL.

### Simulation result

The saved XSIM log shows:

- `Outputs checked = 16`
- `Errors = 0`
- `RESULT: PASS`

So the impulse response of the RTL matches the expected fixed-point reference used by the testbench.

---

## Vivado synthesis and implementation

### Target device
The Vivado project targets:

- **Xilinx Artix-7**
- **Part: xc7a35tcpg236-1**

### Clock constraint
Constraint file:

`Hardware Architecture/hardware_architecture.srcs/constrs_1/new/fir16_constraints.xdc`

```tcl
create_clock -name clk -period 10.000 [get_ports clk]
```

So the implementation is constrained for a **100 MHz** clock.

### Post-implementation timing summary

From the routed timing report:

- **Worst setup slack:** `4.069 ns`
- **Worst hold slack:** `0.159 ns`
- **Clock period constraint:** `10.000 ns`

This means the design **meets timing at 100 MHz**.

### Resource utilization

From the utilization report:

| Resource | Used |
|---|---:|
| Slice LUTs | 378 |
| Slice Registers | 607 |
| DSPs | 8 |
| Bonded IOB | 36 |
| BUFG | 1 |

The `8 DSPs` match the symmetric architecture choice: only 8 unique coefficient multiplications are required instead of 16.

### Power summary

From the routed power report:

| Metric | Value |
|---|---:|
| Total on-chip power | 0.106 W |
| Dynamic power | 0.035 W |
| Device static power | 0.070 W |

---

## Repository structure

```text
Signal Processing Hardware/
├── Algorithm Design/
│   ├── fir_fixed_point_analysis.m
│   └── fir_float_design.m
│
├── Hardware Architecture/
│   ├── hardware_architecture.xpr
│   ├── hardware_architecture.srcs/
│   │   ├── constrs_1/new/fir16_constraints.xdc
│   │   ├── sim_1/new/tb_fir16_symmetric_q15.v
│   │   └── sources_1/new/fir16_symmetric_q15.v
│   ├── hardware_architecture.runs/
│   ├── hardware_architecture.sim/
│   ├── hardware_architecture.cache/
│   └── ...
│
├── Output Screenshots/
│   ├── 1.16-Tap FIR Low-Pass Filter Coefficients.jpg
│   ├── 2. Frequency Response of 16-Tap FIR Low-Pass Filter.jpg
│   ├── 3. Signals.jpg
│   ├── 4. Input vs Filtered Output.jpg
│   ├── 5. Expected vs Filtered Output.jpg
│   ├── 6. Spectrum of Input and Output.jpg
│   ├── 7. Floating vs Fixed-Point FIR Coefficients.jpg
│   ├── 8. Coefficient Quantization Error.jpg
│   ├── 9. Frequency Response Comparison.jpg
│   ├── 10. Magnitude Response Error.jpg
│   ├── 11. Filtered Output Comparison.jpg
│   ├── 12. Output Error.jpg
│   ├── 13. Spectrum of Filtered Outputs.jpg
│   ├── 14. Coefficient Comparison Table.png
│   ├── 15. Behavioral Simulation .png
│   ├── 16. Schematic.png
│   ├── 17. Design Testing Summary.png
│   └── 18. Power Summary.png
│
├── Problem Statement.pdf
|
└── Report.pdf
```

---

## How to run the project

### Run the MATLAB part

Open MATLAB in the `Algorithm Design` folder and run:

```matlab
fir_float_design
fir_fixed_point_analysis
```

This generates the plots and fixed-point error analysis.

### Run the RTL simulation in Vivado

Open the project:

```text
Hardware Architecture/hardware_architecture.xpr
```

Then:

1. open **Simulation**,
2. run the testbench `tb_fir16_symmetric_q15.v`,
3. inspect the waveform or the simulation log,
4. verify that the test ends with `RESULT: PASS`.

### Run synthesis / implementation

Inside Vivado:

1. run **Synthesis**,
2. run **Implementation**,
3. check:
   - utilization report,
   - timing summary,
   - power report,
   - schematic viewer.

---

## What this project demonstrates

This project is useful as a compact example of:

- MATLAB-to-hardware DSP workflow,
- FIR coefficient quantization,
- fixed-point thinking for RTL,
- symmetry-based multiplier reduction,
- pipelined FIR implementation,
- basic FPGA timing/resource/power analysis.

---

## Notes

- The archive currently includes many **Vivado-generated files** (`.runs`, `.cache`, `.sim`, checkpoints, reports, logs, etc.).  
  For a cleaner public GitHub repository, it is usually better to keep the source files and final reports/screenshots, and avoid committing large generated artifacts unless they are specifically required.

- The hardware implementation in this repo is **Q1.15 only**, even though the MATLAB comparison also studies **Q2.14**.

- The current RTL verification is an **impulse-response testbench**. A stronger next step would be to compare long streaming outputs directly against MATLAB-generated golden vectors.

---

## Possible next improvements

- add MATLAB-generated golden input/output vectors for RTL co-simulation,
- add a self-checking streaming testbench,
- add output samples to files for direct MATLAB comparison,
- create a source-only repo layout separate from generated Vivado artifacts,
- add a block diagram of the symmetric FIR datapath,
- add a parameterized FIR version instead of a fixed 16-tap design.

---

## Author

**Rishit Goyal**  
Electrical Engineering, IIT Mandi
