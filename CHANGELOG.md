# Changelog

All notable changes to this project are documented in this file.

The project follows semantic versioning for published releases.

## [5.0.1] - 2026-07-23

### Fixed

- Regenerated `reports/signoff/source_files.sha256` from the 11 active RTL,
  testbench and flow-input files in the clean public repository.
- Removed stale checksum references to development backups, experimental CLA
  variants, branch-comparison files and legacy SDF testbenches that are not
  part of the published V5 ALU flow.
- Updated hashes for the cleaned self-checking SystemVerilog and Verilator
  testbenches.

### Physical-design status

- No RTL functionality changed.
- No constraints or OpenLane configuration changed.
- No GDSII, PPA, timing or physical-signoff results changed.
- The authoritative signoff run remains `RUN_2026-07-22_20-04-38`.

## [Unreleased]

No active functional changes.

## [5.0.0] - 2026-07-23

### Added

- Complete 16-operation 4-bit ALU control map.
- RISC-V-style ADD, SUB, SLT, SLTU, XOR, OR, AND, SLL, SRL and SRA.
- Rotate-left and rotate-right operations.
- BSET, BCLR, BINV and BEXT single-bit operations.
- Shared shift and rotate datapath.
- Registered result interface with asynchronous active-low reset.
- Normal and test-mode result update enables.
- Deterministic SystemVerilog and Verilator regressions.
- 100% RTL coverage.
- Complete OpenLane 2.3.10 RTL-to-GDSII implementation.
- Multi-corner post-route timing signoff.
- Curated GDS, DEF, LEF, netlist, SDC, SDF, SPEF, SPICE and ODB views.
- SHA-256 source, verification and release manifests.
- Architecture, verification and physical-design documentation.

### Changed

- Removed architectural Z, N, C and V flags from the RISC-V-style ALU.
- Selected inferred arithmetic over the evaluated explicit carry-lookahead
  implementation for the signed-off 8-bit design.
- Shared shift-related resources to improve area efficiency.
- Expanded the physical floorplan to close placement, routing and timing.
- Excluded `sky130_fd_sc_hd__nor4b_1` after max-slew investigation.

### Signoff

- Clock period: 7.0 ns.
- Setup WNS: +0.050429 ns.
- Hold WNS: +0.410954 ns.
- Setup and hold violations: 0.
- Max slew and capacitance violations: 0.
- Magic and KLayout DRC errors: 0.
- LVS errors: 0.
- Antenna violations: 0.
- GDS XOR differences: 0.

### Limitations

- EQY formal equivalence was not enabled.
- True timing SDF simulation is tool-limited by the installed Icarus version.
- IR-drop reporting does not include explicit `VSRC_LOC_FILES`.
- Power values are analysis results, not measured silicon data.
