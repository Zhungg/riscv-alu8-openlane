# Physical Design and Signoff

## Signoff identity

| Item | Value |
|---|---|
| Release | `v5.0.0` |
| Design | `alu_8bit` |
| Signoff run | `RUN_2026-07-22_20-04-38` |
| OpenLane | 2.3.10 |
| PDK | SKY130A |
| Standard-cell library | `sky130_fd_sc_hd` |
| Clock port | `clk` |
| Clock period | 7.0 ns |
| Synthesis strategy | `AREA 0` |
| Physical signoff | PASS |

The 7.0 ns constraint corresponds to a nominal constrained frequency of
approximately 142.86 MHz. This is a timing constraint, not a measured silicon
frequency.

## Authoritative configuration

The source OpenLane configuration is:

~~~text
openlane/config.json
~~~

The fully resolved configuration used by the signoff run is:

~~~text
reports/signoff/resolved.json
~~~

The resolved configuration is authoritative because it captures default,
PDK-derived and user-specified values after OpenLane configuration resolution.

## Floorplan

| Parameter | Value |
|---|---:|
| Die dimensions | 82 µm × 82 µm |
| Die area | 6,724 µm² |
| Core area | 4,239.07 µm² |
| Floorplan core utilization target | 50% |
| Placement target density | 65% |
| Final instance utilization | 60.06% |

The die was enlarged during physical-design iteration to provide sufficient
placement and routing margin for the bit-manipulation datapath and timing
repair cells.

The final utilization remains below the placement target, leaving routing and
repair headroom.

## Synthesis configuration

The final synthesis strategy is:

~~~text
SYNTH_STRATEGY = AREA 0
~~~

The active RTL contains:

- shared add/subtract arithmetic;
- comparison logic reusing subtraction;
- logical operations;
- shared shift and rotate resources;
- single-bit update and extract logic;
- eight registered output bits.

An explicit carry-lookahead adder was evaluated but was not selected for the
final 8-bit implementation.

The following standard cell was excluded from mapping and repair:

~~~text
sky130_fd_sc_hd__nor4b_1
~~~

This exclusion was introduced after physical timing and slew analysis showed
that the cell contributed to difficult max-slew behavior in the implemented
design.

## Timing-repair configuration

Important resolved settings include:

| Parameter | Value |
|---|---:|
| Post-global-route timing repair | Enabled |
| Design repair max-slew margin | 30% |
| Global-route repair max-slew margin | 30% |
| Placement setup slack margin | 0.20 ns |
| Placement hold slack margin | 0.10 ns |
| Global-route setup slack margin | 0.25 ns |
| Global-route hold slack margin | 0.05 ns |

Timing repair is evaluated across the configured resizer corners.

## Routing configuration

| Parameter | Value |
|---|---:|
| Minimum routing layer | `met1` |
| Maximum routing layer | `met5` |
| Global-routing adjustment | 0.3 |
| Allow routing congestion | False |
| Heuristic diode insertion | Disabled |
| Diodes on ports | None |

The final routed design reports:

| Metric | Result |
|---|---:|
| Routed wire length | 6,630 µm |
| Via count | 2,224 |
| Routing DRC errors | 0 |
| Antenna-violating nets | 0 |

## Implementation flow

~~~mermaid
flowchart TB
    RTL["SystemVerilog RTL"] --> SYN["Yosys synthesis"]
    SYN --> FP["Floorplan and PDN"]
    FP --> PLACE["Global and detailed placement"]
    PLACE --> CTS["Clock-tree synthesis"]
    CTS --> REPAIR["Timing and design repair"]
    REPAIR --> ROUTE["Global and detailed routing"]
    ROUTE --> RCX["Parasitic extraction"]
    RCX --> STA["Multi-corner STA"]
    STA --> SIGNOFF["DRC, LVS, antenna and XOR"]
    SIGNOFF --> GDS["Final GDSII"]
~~~

The OpenLane Classic flow performs:

1. Verilator lint
2. Yosys synthesis
3. SDC validation
4. Floorplanning
5. Power connection and PDN generation
6. Global placement
7. I/O placement
8. Detailed placement
9. Clock-tree synthesis
10. Post-CTS timing repair
11. Global routing
12. Antenna analysis and repair
13. Post-global-route timing repair
14. Detailed routing
15. Fill insertion
16. Parasitic extraction
17. Multi-corner post-PnR STA
18. IR-drop reporting
19. Magic and KLayout stream-out
20. Magic and KLayout DRC
21. SPICE extraction
22. Netgen LVS
23. Final setup, hold, slew and capacitance checks

## Area results

| Metric | Result |
|---|---:|
| Standard-cell instances | 356 |
| Standard-cell instance area | 2,546.19 µm² |
| Die area | 6,724 µm² |
| Core area | 4,239.07 µm² |
| Instance utilization | 60.0649% |

Instance area represents placed standard-cell area, not total die area.

## Power results

| Component | Result |
|---|---:|
| Internal power | 0.250166 mW |
| Switching power | 0.159591 mW |
| Leakage power | 0.000002987 mW |
| Total reported power | 0.409760 mW |

These values are OpenLane analysis results under the flow's activity
assumptions. They are not measured silicon power.

No activity-annotated workload representative of a complete CPU application
is claimed.

## Multi-corner timing signoff

The final post-route STA includes nominal, minimum and maximum parasitic
extraction across typical, slow and fast process corners.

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

The worst setup result occurs at the slow process corner and remains positive.

Intermediate `RSZ-0062` warnings reported that some setup violations could not
be repaired at those intermediate stages. They do not represent final signoff
failures because extracted post-route STA reports positive setup slack and zero
setup violations.

The complete timing table is available at:

~~~text
reports/signoff/timing_summary.rpt
~~~

## Physical verification

| Verification | Final result |
|---|---:|
| Routing DRC | 0 errors |
| Magic DRC | 0 errors |
| KLayout DRC | 0 errors |
| LVS | 0 errors |
| Antenna | 0 violating nets |
| GDS XOR | 0 differences |
| Illegal overlap | PASS |
| Flow errors | 0 |

The final GDS, netlists and extracted views are stored in:

~~~text
release/v5.0/final/
~~~

## IR-drop result

The flow reports a worst IR drop of:

~~~text
0.0000427 V
~~~

However, `VSRC_LOC_FILES` was not provided. The reported value should therefore
be treated as indicative block-level analysis only.

A top-level chip or tapeout-oriented integration must define realistic voltage
source locations before using IR-drop results as a manufacturing signoff
criterion.

## Warning assessment

The preserved warning log is:

~~~text
reports/signoff/warning.log
~~~

| Warning | Interpretation |
|---|---|
| `GRT-0097` | Intermediate global-routing state; final routing completed |
| `RSZ-0062` | Intermediate timing repair incomplete; final STA passed |
| `DRT-0349` | LEF58 enclosure feature unsupported by this OpenROAD version |
| Long-wire threshold unset | Optional long-wire checker was skipped |
| `VSRC_LOC_FILES` unset | IR-drop result is indicative, not top-level signoff |

The `DRT-0349` messages did not produce final Magic or KLayout DRC errors.

## Signoff switches

The resolved configuration enables:

- post-global-route timing repair;
- IR-drop reporting;
- LVS;
- Magic DRC;
- KLayout DRC;
- KLayout XOR.

EQY formal equivalence is disabled and is not claimed.

## Final deliverables

The release package includes the generated views where available:

| View | Purpose |
|---|---|
| GDS | Fabrication layout |
| DEF | Placed and routed physical database exchange |
| LEF | Abstract physical view |
| Liberty | Timing and power model |
| Verilog netlist | Functional gate-level connectivity |
| Powered netlist | Netlist with explicit power connections |
| SDC | Timing constraints |
| SDF | Delay annotation |
| SPEF | Extracted parasitics |
| SPICE | Extracted circuit connectivity |
| ODB | OpenROAD physical database |
| Metrics | Machine-readable signoff results |

Release integrity is protected by:

~~~text
release/v5.0/SHA256SUMS
~~~

## Reproducing the flow

From the repository root:

~~~bash
make openlane
~~~

The Makefile uses:

~~~text
ghcr.io/efabless/openlane2:2.3.10
~~~

The expected PDK location is controlled through `PDK_ROOT`, which defaults to:

~~~text
$HOME/.volare
~~~

A new OpenLane run may produce small PPA differences when tool, PDK, host
threading or optimization behavior changes. The published metrics correspond
specifically to the recorded signoff run and resolved configuration.

## Signoff limitations

The project does not claim:

- silicon measurement;
- foundry tapeout approval;
- pad-ring or package integration;
- top-level power-source modeling;
- formal EQY equivalence;
- true SDF simulation pass with the installed Icarus version;
- complete CPU workload-based power activity.

Within the documented block-level scope, the final design passes timing, DRC,
LVS, antenna and GDS XOR checks.
