# ALU 8-bit RISC-V V5 Signoff

## Release

- Signoff run: `openlane/runs/RUN_2026-07-22_20-04-38`
- OpenLane: 2.3.10
- PDK: sky130A
- Clock period: 7.0 ns
- Physical signoff: **PASS**
- SDF simulation: **TOOL_LIMITED_ICARUS_SPECIFY_SDF**

## PPA

| Metric | Value |
|---|---:|
| Instance count | 356 |
| Instance area | 2546.1900 µm² |
| Utilization | 60.06% |
| Total power | 0.409760 mW |
| Wire length | 6630 µm |
| Via count | 2224 |
| IR drop worst | 0.000042700 V |

## Timing

| Check | Value |
|---|---:|
| Setup WNS | 0.050429 ns |
| Setup TNS | 0.000000 ns |
| Setup violations | 0 |
| Hold WNS | 0.410954 ns |
| Hold TNS | 0.000000 ns |
| Hold violations | 0 |
| Max slew violations | 0 |
| Max capacitance violations | 0 |

## Physical verification

| Check | Errors |
|---|---:|
| Routing DRC | 0 |
| Magic DRC | 0 |
| KLayout DRC | 0 |
| LVS | 0 |
| Antenna | 0 |
| GDS XOR | 0 |

## Verification status

- RTL simulation: PASS
- Verilator regression: PASS
- RTL coverage: 100%
- Functional gate-level simulation: PASS
- Multi-corner post-PnR STA: PASS
- True SDF simulation: TOOL-LIMITED by installed Icarus
