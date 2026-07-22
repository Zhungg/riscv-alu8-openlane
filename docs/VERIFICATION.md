# Verification

## Verification objective

The verification strategy checks:

- functional correctness for all 16 ALU operations;
- asynchronous reset behavior;
- result-register update and hold behavior;
- `scan_en` update-enable bypass behavior;
- signed and unsigned comparison corner cases;
- shift, rotate and bit-index boundary cases;
- deterministic randomized regression;
- RTL coverage closure;
- physical signoff consistency.

Verification is self-checking. A nonzero error count causes the simulation to
terminate with a failure status.

## Verification hierarchy

| Layer | Implementation | Purpose |
|---|---|---|
| RTL lint | Verilator | Structural and coding-rule checks |
| RTL simulation | Icarus Verilog | SystemVerilog reference-model checking |
| Compiled simulation | Verilator C++ | Independent deterministic regression |
| RTL coverage | Verilator coverage | Executed RTL coverage closure |
| Functional GLS | Final V5 recorded result | Post-synthesis functional behavior |
| Post-PnR STA | OpenROAD | Multi-corner timing signoff |
| Physical checks | Magic, KLayout, Netgen | DRC, XOR and LVS signoff |

## Active testbenches

| File | Purpose |
|---|---|
| `tb/tb_alu_8bit.sv` | Self-checking SystemVerilog RTL regression |
| `tb/tb_alu_8bit_verilator.cpp` | Independent C++ Verilator regression |

The two active testbenches implement independent golden models but use the same
4-bit ALU control map.

SDF investigation files are retained separately under:

~~~text
archive/investigations/icarus_sdf/
~~~

They are not part of the default regression.

## Directed verification

Directed tests exercise:

- asynchronous reset assertion and release;
- result update with `en = 1`;
- result hold with `en = 0` and `scan_en = 0`;
- update through `scan_en = 1`;
- every ALU operation;
- zero and all-ones operands;
- signed minimum and maximum values;
- addition wraparound;
- subtraction wraparound;
- signed-overflow comparison cases;
- unsigned comparison borrow cases;
- zero and maximum shift amounts;
- rotate boundary cases;
- every bit position for bit operations.

## Randomized regression

The regression uses a deterministic pseudo-random sequence with seed:

~~~text
0x1badf00d
~~~

Deterministic stimulus provides both broad input exploration and reproducible
failures.

The final V5 regressions report:

| Regression | Tests | Errors |
|---|---:|---:|
| Icarus RTL | 10,035 | 0 |
| Verilator | 10,035 | 0 |

## Golden-model behavior

The golden models implement the operation independently from the RTL.

Representative expressions include:

~~~text
ADD  = a + b
SUB  = a - b
SLT  = signed(a) < signed(b)
SLTU = unsigned(a) < unsigned(b)
XOR  = a ^ b
OR   = a | b
AND  = a & b
~~~

Shift and bit operations use the three least-significant bits of operand `b`
for the signed-off 8-bit configuration.

The registered reference state changes only when `en | scan_en` is true.

## Lint

Run:

~~~bash
make lint
~~~

The target invokes Verilator with `-Wall` and the active `alu_8bit` hierarchy.

Expected result:

~~~text
Lint status=0
~~~

The preserved lint output is:

~~~text
reports/verification/lint.log
~~~

## RTL simulation

Run:

~~~bash
make rtl
~~~

Expected summary:

~~~text
RTL tests=10035 errors=0 seed=0x1badf00d
RTL RISC-V ALU VERIFICATION PASSED
~~~

The preserved output is:

~~~text
reports/verification/rtl_simulation.log
~~~

## Verilator regression

Run:

~~~bash
make verilator
~~~

Expected summary:

~~~text
Verilator tests=10035 errors=0 seed=0x1badf00d
VERILATOR RISC-V ALU VERIFICATION PASSED
~~~

The Verilator model is implemented in
`tb/tb_alu_8bit_verilator.cpp`.

## Coverage

Run:

~~~bash
make coverage
~~~

This target executes the Verilator regression and generates an annotated report
from `coverage_riscv_v5.dat`.

Expected result:

~~~text
Total coverage (...) 100.00%
~~~

The preserved console output is:

~~~text
reports/verification/verilator_coverage.log
~~~

Generated coverage databases and annotated build directories are excluded from
Git.

## Functional gate-level result

The V5 project records functional gate-level verification as PASS in:

~~~text
reports/signoff/SIGNOFF_REPORT.md
~~~

This result belongs to the original V5 implementation. The clean GitHub package
does not claim that a new GLS run was performed after packaging.

The final physical netlists remain available under:

~~~text
release/v5.0/final/nl/
release/v5.0/final/pnl/
~~~

## SDF limitation

True timing-annotated SDF simulation is recorded as:

~~~text
TOOL_LIMITED_ICARUS_SPECIFY_SDF
~~~

The installed Icarus Verilog version does not fully support the specify and
interconnect timing behavior required by the SKY130 timing models.

Consequently:

- true SDF timing simulation is not reported as PASS;
- the limitation is not classified as an RTL functional failure;
- timing signoff relies on extracted multi-corner OpenROAD STA;
- diagnostic testbenches and status reports are retained for traceability.

The authoritative status is stored in:

~~~text
reports/signoff/SDF_STATUS.txt
~~~

## Formal equivalence

OpenLane EQY formal equivalence was disabled in the final run.

The project therefore does not claim formal RTL-to-netlist equivalence. The
verification evidence consists of RTL regressions, recorded functional GLS,
coverage and physical signoff.

## Multi-corner timing verification

The final post-route STA covers:

- nominal, minimum and maximum extraction;
- typical, slow and fast process corners;
- setup and hold analysis;
- maximum slew checks;
- maximum capacitance checks.

Final overall results:

| Check | Result |
|---|---:|
| Setup WNS | +0.050429 ns |
| Setup TNS | 0 ns |
| Setup violations | 0 |
| Hold WNS | +0.410954 ns |
| Hold TNS | 0 ns |
| Hold violations | 0 |
| Max slew violations | 0 |
| Max capacitance violations | 0 |

The complete summary is stored in:

~~~text
reports/signoff/timing_summary.rpt
~~~

## Physical verification

| Check | Result |
|---|---:|
| Routing DRC | 0 errors |
| Magic DRC | 0 errors |
| KLayout DRC | 0 errors |
| LVS | 0 errors |
| Antenna | 0 violating nets |
| GDS XOR | 0 differences |

These checks are reported by the final OpenLane flow and captured in the
signoff metrics.

## Evidence integrity

Verification log checksums are stored in:

~~~text
reports/verification/logs.sha256
~~~

Verify them using:

~~~bash
sha256sum -c reports/verification/logs.sha256
~~~

Source and flow checksums are stored in:

~~~text
reports/signoff/source_manifest.sha256
~~~

Verify them using:

~~~bash
sha256sum -c reports/signoff/source_manifest.sha256
~~~

## Clean verification procedure

For a complete clean RTL verification:

~~~bash
make clean
make lint
make rtl
make coverage
~~~

Required completion criteria:

- lint exits with status zero;
- both regressions report zero errors;
- coverage reports 100%;
- source and log manifests pass SHA-256 verification.

The OpenLane physical flow is intentionally separate because it requires the
SKY130A PDK and substantially more runtime.
