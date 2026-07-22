# Architecture

## Design objective

The design is a compact, registered 8-bit ALU intended for RTL and
physical-design exploration using RISC-V-style integer operation semantics.

The physical implementation targets the SKY130A PDK with the
`sky130_fd_sc_hd` standard-cell library.

The ALU is not a complete RISC-V execution stage. Instruction decode, register
files, branch control, memory access and multiplication remain outside the
signed-off datapath.

## Top-level interface

The top-level module is `alu_8bit`.

| Port | Direction | Width | Description |
|---|---:|---:|---|
| `clk` | Input | 1 | Result-register clock |
| `rst_n` | Input | 1 | Asynchronous active-low reset |
| `en` | Input | 1 | Normal result update enable |
| `scan_en` | Input | 1 | Test-mode update-enable bypass |
| `a` | Input | `WIDTH` | First operand |
| `b` | Input | `WIDTH` | Second operand and shift/bit index |
| `alucontrol` | Input | 4 | Internal operation selection |
| `result` | Output | `WIDTH` | Registered result |

Physical signoff uses `WIDTH = 8`.

## Sequential contract

The combinational core continuously calculates `next_result`. The top-level
register implements:

~~~systemverilog
always_ff @(posedge clk or negedge rst_n) begin
    if (!rst_n)
        result <= '0;
    else if (en | scan_en)
        result <= next_result;
end
~~~

Consequently:

- reset clears `result` asynchronously;
- an enabled rising edge captures the selected ALU result;
- the output holds its previous value when both enables are low;
- the registered interface has one output-update edge of latency.

`scan_en` is an update-enable bypass for test use. It is not a complete scan
chain or scan-in/scan-out interface.

## RTL hierarchy

~~~mermaid
flowchart TB
    TOP["alu_8bit<br/>Registered wrapper"] --> CORE["alu_core<br/>Control and result selection"]
    CORE --> ADD["alu_addsub_unit"]
    CORE --> LOGIC["alu_logic_unit"]
    CORE --> SHIFT["alu_shift_unit"]
    CORE --> BIT["alu_bitmanip_unit"]
    CORE --> CMP["alu_compare_unit"]
    ADD --> MUX["Result selection"]
    LOGIC --> MUX
    SHIFT --> MUX
    BIT --> MUX
    CMP --> MUX
    MUX --> REG["result register"]
~~~

## Module ownership

| Module | Responsibility |
|---|---|
| `alu_8bit` | Registered interface, reset and update enable |
| `alu_core` | Control decode and functional-result selection |
| `alu_addsub_unit` | Addition, subtraction, overflow and borrow |
| `alu_logic_unit` | AND, OR and XOR |
| `alu_shift_unit` | Logical and arithmetic shifts |
| `alu_bitmanip_unit` | Rotate, bit set, clear, invert and extract |
| `alu_compare_unit` | Signed and unsigned less-than results |

## Functional partitioning

| Datapath | Operations |
|---|---|
| Arithmetic | ADD, SUB |
| Comparison | SLT, SLTU |
| Logic | XOR, OR, AND |
| Shift | SLL, SRL, SRA |
| Rotate | ROL, ROR |
| Bit update/extract | BSET, BCLR, BINV, BEXT |

All 16 values of `alucontrol[3:0]` are assigned.

## Arithmetic path

ADD, SUB, SLT and SLTU share one add/subtract path.

Subtraction uses two's-complement arithmetic:

~~~text
a - b = a + (~b) + 1
~~~

The subtract control selects operand inversion and the least-significant
carry-in. The arithmetic unit also generates the overflow and borrow
information required by the comparison unit.

An explicit carry-lookahead implementation was evaluated during development.
For the signed-off 8-bit SKY130 configuration, inferred arithmetic provided the
better physical tradeoff and was selected.

This decision is specific to the 8-bit implementation. Wider datapaths require
a new architecture comparison.

## Comparison path

Signed less-than reuses the subtraction result:

~~~text
signed_less = sign(sub_result) XOR subtraction_overflow
~~~

Unsigned less-than uses subtraction borrow:

~~~text
unsigned_less = subtraction_borrow
~~~

SLT and SLTU return either zero or one. All upper result bits are cleared.

The design does not generate architectural Z, N, C or V flags. RISC-V
comparison behavior is expressed through explicit result values.

## Logic path

The logic unit produces the three base bitwise results:

~~~text
and_result = a & b
or_result  = a | b
xor_result = a ^ b
~~~

There is no dedicated NOT opcode because all 4-bit control values are assigned.
Bitwise inversion can be generated using XOR with an all-ones operand.

## Shift and rotate path

For an 8-bit configuration:

~~~text
shift_amount = b[2:0]
~~~

The datapath supports:

- SLL: logical shift left;
- SRL: logical shift right;
- SRA: arithmetic shift right;
- ROL: rotate left;
- ROR: rotate right.

Shift and rotate resources were shared to reduce duplicated barrel-shifter
logic. Synthesis exploration showed a lower area than the unshared variant.

## Single-bit path

The least-significant bits of `b` select a bit position.

For `WIDTH = 8`:

~~~text
bit_index = b[2:0]
bit_mask  = 8'b1 << bit_index
~~~

The operations are:

~~~text
BSET = a | bit_mask
BCLR = a & ~bit_mask
BINV = a ^ bit_mask
BEXT = (a >> bit_index) & 1
~~~

BEXT returns the extracted value in `result[0]` and clears the upper result
bits.

## Result selection

`alu_core` selects one functional result according to `alucontrol`. The
combinational result is forwarded as `next_result` to the top-level register.

The default value is zero. Because all 16 control values are assigned, the
default branch primarily protects simulation behavior when control contains
unknown values.

## Clock-enable interpretation

The RTL specifies update-enable behavior, not a required physical
clock-gating topology.

Synthesis may implement the behavior using feedback multiplexing, clock-gating
resources or another equivalent standard-cell structure. The architectural
requirement is that `result` holds whenever both enables are low.

## Parameterization boundary

The RTL exposes a `WIDTH` parameter, but all published verification and
physical results apply to `WIDTH = 8`.

Changing the width requires repeating:

- shift and bit-index review;
- directed and randomized verification;
- coverage closure;
- synthesis architecture exploration;
- timing constraints;
- floorplanning and complete physical signoff.

The published 8-bit PPA results must not be extrapolated directly to a wider
implementation.

## Excluded execution units

The signed-off ALU excludes:

- multiplication and division;
- branch-target and program-counter logic;
- instruction decode;
- register-file access;
- load/store address generation;
- CSR and privilege logic;
- pipeline control.

A multiplier is normally implemented as a separate execution unit for a
processor supporting the RISC-V M extension.

## Final architecture decisions

| Topic | Final V5 decision |
|---|---|
| Output | Registered |
| Reset | Asynchronous active-low |
| Enable | `en | scan_en` |
| Flags | No architectural ZNCV |
| Arithmetic | Inferred shared add/subtract |
| Comparison | Reuses subtraction |
| Shift/rotate | Shared resources |
| Multiplier | Outside the ALU |
| Dedicated NOT | Not implemented |
| Signed-off width | 8 bits |
