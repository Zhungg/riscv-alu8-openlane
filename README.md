# 8-bit RISC-V-style ALU: RTL to GDSII

![RTL](https://img.shields.io/badge/RTL-SystemVerilog-4B32C3)
![OpenLane](https://img.shields.io/badge/OpenLane-2.3.10-006699)
![PDK](https://img.shields.io/badge/PDK-SKY130A-4C8C2B)
![License](https://img.shields.io/badge/License-Apache--2.0-blue)
![Signoff](https://img.shields.io/badge/Physical%20Signoff-PASS-brightgreen)
![Coverage](https://img.shields.io/badge/RTL%20Coverage-100%25-brightgreen)

A synthesizable, registered 8-bit ALU implemented in SystemVerilog and taken
through a complete RTL-to-GDSII flow using OpenLane 2.3.10 and the SKY130A
open-source PDK.

The design follows RISC-V integer-ALU operation semantics and includes selected
single-bit and rotate operations. The 4-bit `alucontrol` input is an internal
ALU control encoding, not a RISC-V instruction encoding.

> This is an 8-bit physical-design study, not a complete ISA-compliant
> RISC-V processor.

## Final release

| Item | Value |
|---|---|
| Release | `v5.0.0` |
| Design | `alu_8bit` |
| Signoff run | `RUN_2026-07-22_20-04-38` |
| OpenLane | 2.3.10 |
| PDK | SKY130A |
| Standard-cell library | `sky130_fd_sc_hd` |
| Clock period | 7.0 ns |
| Physical signoff | PASS |
| RTL coverage | 100% |

Curated physical-design deliverables are stored under
[`release/v5.0`](release/v5.0).

## Features

- Parameterized datapath width, physically signed off at 8 bits.
- Registered `result` output.
- Asynchronous active-low reset.
- Result update enable using `en | scan_en`.
- Arithmetic, comparison, logic, shift and rotate operations.
- Single-bit set, clear, invert and extract operations.
- Shared arithmetic and shift-related resources.
- No architectural Z, N, C or V flags.
- No multiplier in the active ALU.
- No dedicated NOT opcode.

Bitwise NOT can be produced using XOR with an all-ones operand. Multiplication
belongs to a separate execution unit when implementing the RISC-V M extension.

## Interface behavior

The combinational datapath continuously calculates the next result. The
registered output behaves as follows:

~~~systemverilog
if (!rst_n)
    result <= '0;
else if (en | scan_en)
    result <= next_result;
~~~

When both `en` and `scan_en` are low, the output retains its previous value.

`scan_en` acts as a test-enable bypass. It does not by itself implement a
complete scan chain.

## Supported operations

| `alucontrol` | Operation | Result |
|---|---|---|
| `0000` | ADD | `a + b` |
| `0001` | SLL | `a << shamt` |
| `0010` | SLT | signed `a < b` |
| `0011` | SLTU | unsigned `a < b` |
| `0100` | XOR | `a ^ b` |
| `0101` | SRL | logical `a >> shamt` |
| `0110` | OR | `a | b` |
| `0111` | AND | `a & b` |
| `1000` | SUB | `a - b` |
| `1001` | ROL | rotate left |
| `1010` | ROR | rotate right |
| `1011` | BSET | set the selected bit |
| `1100` | BCLR | clear the selected bit |
| `1101` | SRA | arithmetic `a >>> shamt` |
| `1110` | BINV | invert the selected bit |
| `1111` | BEXT | extract the selected bit |

For `WIDTH = 8`, the shift amount and bit index use `b[2:0]`.

## Architecture

~~~mermaid
flowchart TB
    INPUT["a, b, alucontrol"] --> CORE["alu_core"]
    CORE --> ARITH["Add/Sub"]
    CORE --> LOGIC["Logic"]
    CORE --> SHIFT["Shift/Rotate"]
    CORE --> BIT["Single-bit operations"]
    CORE --> CMP["Compare"]
    ARITH --> SELECT["Result selection"]
    LOGIC --> SELECT
    SHIFT --> SELECT
    BIT --> SELECT
    CMP --> SELECT
    SELECT --> REG["Registered result"]
~~~

The active RTL hierarchy contains:

- `alu_8bit`: registered top-level wrapper;
- `alu_core`: operation decode and result selection;
- `alu_addsub_unit`: shared addition/subtraction datapath;
- `alu_logic_unit`: AND, OR and XOR;
- `alu_shift_unit`: logical and arithmetic shifts;
- `alu_bitmanip_unit`: rotate and single-bit operations;
- `alu_compare_unit`: signed and unsigned comparison.

An explicit carry-lookahead adder was evaluated during architecture
exploration. At this 8-bit SKY130 design point, the inferred arithmetic
implementation produced the better physical-design tradeoff and was retained.

## Verification

| Check | Result |
|---|---:|
| Verilator lint | PASS |
| RTL simulation | PASS |
| RTL deterministic regression | 10,035 tests, 0 errors |
| Verilator deterministic regression | 10,035 tests, 0 errors |
| RTL coverage | 100% |
| Functional gate-level simulation | PASS, recorded V5 result |
| Multi-corner post-PnR STA | PASS |
| Magic DRC | 0 errors |
| KLayout DRC | 0 errors |
| LVS | 0 errors |
| Antenna violations | 0 |
| GDS XOR differences | 0 |

True timing-annotated SDF simulation is recorded as
`TOOL_LIMITED_ICARUS_SPECIFY_SDF`. The installed Icarus Verilog version does
not fully support the required specify/interconnect timing behavior. This
limitation is documented and is not reported as an SDF pass.

Formal equivalence using EQY was not enabled in the final OpenLane run and is
not claimed.

## Physical-design results

The following values come from the final multi-corner post-route analysis.

| Metric | Result |
|---|---:|
| Standard-cell instances | 356 |
| Instance area | 2,546.19 µm² |
| Die area | 6,724 µm² |
| Core area | 4,239.07 µm² |
| Instance utilization | 60.06% |
| Clock period | 7.0 ns |
| Setup WNS | +0.050429 ns |
| Hold WNS | +0.410954 ns |
| Setup TNS | 0 ns |
| Hold TNS | 0 ns |
| Setup violations | 0 |
| Hold violations | 0 |
| Max slew violations | 0 |
| Max capacitance violations | 0 |
| Total reported power | 0.409760 mW |
| Routed wire length | 6,630 µm |
| Via count | 2,224 |
| Worst reported IR drop | 0.0000427 V |
| Routing DRC errors | 0 |
| LVS errors | 0 |
| Antenna violations | 0 |
| GDS XOR differences | 0 |

Power is the value reported by the OpenLane analysis flow under its activity
assumptions. It is not a measured silicon value.

## RTL-to-GDSII flow

The implementation flow includes:

1. Verilator lint
2. Yosys synthesis
3. Floorplanning and I/O placement
4. Power-distribution network generation
5. Global and detailed placement
6. Clock-tree synthesis
7. Timing and design repair
8. Global and detailed routing
9. Parasitic extraction
10. Multi-corner post-route STA
11. IR-drop analysis
12. Magic and KLayout stream-out
13. DRC, LVS, antenna and GDS XOR checks

## Quick start

### Requirements

- Docker
- GNU Make
- Icarus Verilog
- Verilator
- SKY130A installed through Volare
- OpenLane Docker image `ghcr.io/efabless/openlane2:2.3.10`

### Lint

~~~bash
make lint
~~~

### RTL simulation

~~~bash
make rtl
~~~

### Verilator regression and coverage

~~~bash
make coverage
~~~

### RTL-to-GDSII

~~~bash
make openlane
~~~

The OpenLane target uses `PDK_ROOT`, which defaults to `$HOME/.volare`.

## Repository structure

~~~text
.
├── rtl/                       Active synthesizable RTL
│   ├── alu_8bit.sv
│   ├── alu_core.sv
│   └── units/
├── tb/                        Self-checking RTL and Verilator testbenches
├── constraints/               Timing constraints
├── openlane/                  Reproducible OpenLane configuration
├── reports/
│   ├── verification/          Lint, RTL and coverage evidence
│   ├── signoff/               Final signoff reports and manifests
│   └── pnr/                   Curated physical-design reports
├── release/v5.0/              Final physical-design deliverables
├── archive/investigations/    Documented tool investigations
├── scripts/                   Reporting and analysis scripts
├── Makefile
└── README.md
~~~

Generated `build/`, waveform and complete `openlane/runs/` directories are not
tracked by Git.

## Reproducibility

The original signoff run ID is stored in:

~~~text
openlane/SIGNOFF_RUN_ID.txt
~~~

The exact resolved configuration and metrics are stored in:

~~~text
reports/signoff/resolved.json
reports/signoff/metrics.csv
~~~

Source and verification checksums are stored in:

~~~text
reports/signoff/source_manifest.sha256
reports/verification/logs.sha256
~~~

## Release integrity

Verify the physical release package with:

~~~bash
cd release/v5.0
sha256sum -c SHA256SUMS
~~~

The release contains GDS, DEF, LEF, netlists, timing constraints, extracted
parasitics, timing models, SPICE and OpenDB views where generated by OpenLane.

## Project scope

The signed-off datapath intentionally excludes:

- multiplier and divider execution units;
- branch-target and program-counter logic;
- instruction decoder;
- register file;
- load/store unit;
- CSR and privilege logic;
- complete CPU pipeline.

The repository focuses on ALU microarchitecture, verification and physical
implementation.

## License

This project is licensed under the
[Apache License 2.0](LICENSE).
