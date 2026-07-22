# Contributing

Contributions that improve verification, documentation, reproducibility or
physical-design quality are welcome.

## Project scope

The active project is an 8-bit registered ALU. Changes should remain within the
ALU datapath unless a proposal explicitly defines a new project boundary.

Multiplier, divider, branch-control, register-file and complete CPU-pipeline
logic are outside the current active scope.

## Development workflow

1. Create a focused branch.
2. Make one logically related change.
3. Run lint and RTL verification.
4. Confirm coverage remains complete.
5. Update documentation for architectural changes.
6. Include physical results when implementation behavior changes.
7. Submit a pull request with evidence.

## Required RTL checks

Run from the repository root:

~~~bash
make clean
make lint
make rtl
make coverage
~~~

Required results:

- Verilator lint exits successfully.
- RTL regression reports zero errors.
- Verilator regression reports zero errors.
- RTL coverage remains at 100%.

## RTL style

- Use synthesizable SystemVerilog.
- Keep combinational and sequential responsibilities separate.
- Provide defaults in combinational processes.
- Avoid unintended latches.
- Preserve parameterization where practical.
- Use explicit widths and signedness.
- Keep reset and enable behavior unchanged unless the interface contract is
  intentionally revised.
- Add directed tests for every new corner case.
- Update both SystemVerilog and C++ golden models when operations change.

## Physical-design changes

A change affecting synthesized logic is not considered physically complete
until the OpenLane flow is rerun.

Include:

- resolved OpenLane configuration;
- final metrics;
- multi-corner timing summary;
- DRC, LVS, antenna and XOR results;
- updated final-view checksums;
- explanation of any new warnings.

Do not replace published PPA numbers with synthesis-only estimates.

## Generated files

Do not commit:

- `build/`;
- simulation waveforms;
- Verilator object directories;
- coverage databases;
- complete `openlane/runs/` directories;
- editor or operating-system temporary files.

Curated signoff reports and release artifacts may be committed under
`reports/` and `release/`.

## Commit messages

Use concise, imperative commit subjects, for example:

~~~text
Add directed rotate boundary tests
Document post-route timing corners
Fix signed comparison reference model
~~~

Keep unrelated formatting and functional changes in separate commits.

## Reporting issues

A useful issue report includes:

- tool and version;
- exact command;
- relevant configuration;
- observed output;
- expected output;
- minimal reproduction;
- whether RTL, synthesis or physical implementation is affected.

Do not include credentials, access tokens or private PDK content.
