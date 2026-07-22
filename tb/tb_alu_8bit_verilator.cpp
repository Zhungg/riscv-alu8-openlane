#include <cstdint>
#include <iostream>
#include <memory>
#include <random>
#include <string>

#include <cstdint>
#include <iostream>
#include <memory>
#include <random>
#include <string>

#include "Valu_8bit.h"
#include "verilated.h"
#include "verilated_cov.h"
#include "verilated_vcd_c.h"

namespace {

constexpr uint8_t ALU_ADD  = 0b0000;
constexpr uint8_t ALU_SUB  = 0b1000;
constexpr uint8_t ALU_ROL  = 0b1001;
constexpr uint8_t ALU_ROR  = 0b1010;
constexpr uint8_t ALU_BSET = 0b1011;
constexpr uint8_t ALU_BCLR = 0b1100;
constexpr uint8_t ALU_BINV = 0b1110;
constexpr uint8_t ALU_BEXT = 0b1111;
constexpr uint8_t ALU_SLL  = 0b0001;
constexpr uint8_t ALU_SLT  = 0b0010;
constexpr uint8_t ALU_SLTU = 0b0011;
constexpr uint8_t ALU_XOR  = 0b0100;
constexpr uint8_t ALU_SRL  = 0b0101;
constexpr uint8_t ALU_SRA  = 0b1101;
constexpr uint8_t ALU_OR   = 0b0110;
constexpr uint8_t ALU_AND  = 0b0111;

uint8_t arithmetic_shift_right(uint8_t value, uint8_t shift) {
    shift &= 0x07u;

    if (shift == 0) {
        return value;
    }

    uint8_t shifted = static_cast<uint8_t>(value >> shift);

    if ((value & 0x80u) != 0) {
        const uint8_t sign_mask =
            static_cast<uint8_t>(0xffu << (8u - shift));

        shifted = static_cast<uint8_t>(shifted | sign_mask);
    }

    return shifted;
}

uint8_t golden_model(uint8_t a, uint8_t b, uint8_t ctrl) {
    const uint8_t shift = static_cast<uint8_t>(b & 0x07u);

    switch (ctrl) {
        case ALU_ADD:
            return static_cast<uint8_t>(a + b);

        case ALU_SUB:
            return static_cast<uint8_t>(a - b);

        case ALU_SLL:
            return static_cast<uint8_t>(a << shift);

        case ALU_SLT:
            return
                static_cast<int8_t>(a) < static_cast<int8_t>(b)
                ? 1u : 0u;

        case ALU_SLTU:
            return a < b ? 1u : 0u;

        case ALU_XOR:
            return static_cast<uint8_t>(a ^ b);

        case ALU_SRL:
            return static_cast<uint8_t>(a >> shift);

        case ALU_SRA:
            return arithmetic_shift_right(a, shift);

        case ALU_OR:
            return static_cast<uint8_t>(a | b);

        case ALU_AND:
            return static_cast<uint8_t>(a & b);

        case ALU_ROL:
            return static_cast<uint8_t>(
                (a << shift) |
                (a >> ((8u - shift) & 0x07u))
            );

        case ALU_ROR:
            return static_cast<uint8_t>(
                (a >> shift) |
                (a << ((8u - shift) & 0x07u))
            );

        case ALU_BSET:
            return static_cast<uint8_t>(
                a | static_cast<uint8_t>(1u << shift)
            );

        case ALU_BCLR:
            return static_cast<uint8_t>(
                a & static_cast<uint8_t>(~(1u << shift))
            );

        case ALU_BINV:
            return static_cast<uint8_t>(
                a ^ static_cast<uint8_t>(1u << shift)
            );

        case ALU_BEXT:
            return static_cast<uint8_t>(
                (a >> shift) & 0x01u
            );

        default:
            return 0u;
    }
}

}  // namespace

int main(int argc, char** argv) {
    Verilated::commandArgs(argc, argv);
    Verilated::traceEverOn(true);

    auto dut = std::make_unique<Valu_8bit>();
    auto trace = std::make_unique<VerilatedVcdC>();

    dut->trace(trace.get(), 99);
    trace->open("alu_verilator_riscv_v5.vcd");

    uint64_t sim_time = 0;
    uint32_t tests     = 0;
    uint32_t errors    = 0;

    uint8_t expected_result = 0;

    auto eval_and_dump = [&]() {
        dut->eval();
        trace->dump(sim_time++);
    };

    auto check = [&](const std::string& label) {
        ++tests;

        const uint8_t dut_result =
            static_cast<uint8_t>(dut->result);

        if (dut_result != expected_result) {
            ++errors;

            std::cerr
                << "[VERILATOR FAIL] " << label
                << " en=" << static_cast<int>(dut->en)
                << " scan=" << static_cast<int>(dut->scan_en)
                << " a=0x" << std::hex
                << static_cast<int>(dut->a)
                << " b=0x"
                << static_cast<int>(dut->b)
                << " ctrl=0x"
                << static_cast<int>(dut->alucontrol)
                << " DUT=0x"
                << static_cast<int>(dut_result)
                << " EXP=0x"
                << static_cast<int>(expected_result)
                << std::dec
                << '\n';
        }
    };

    auto apply_and_check = [&](
        uint8_t en,
        uint8_t scan_en,
        uint8_t a,
        uint8_t b,
        uint8_t ctrl,
        const std::string& label
    ) {
        dut->clk        = 0;
        dut->en         = en;
        dut->scan_en    = scan_en;
        dut->a          = a;
        dut->b          = b;
        dut->alucontrol = ctrl;

        eval_and_dump();

        if (en || scan_en) {
            expected_result = golden_model(a, b, ctrl);
        }

        dut->clk = 1;
        eval_and_dump();

        check(label);
    };

    /*
     * Generate a real asynchronous reset assertion edge.
     */
    dut->clk        = 0;
    dut->rst_n      = 1;
    dut->en         = 0;
    dut->scan_en    = 0;
    dut->a          = 0;
    dut->b          = 0;
    dut->alucontrol = ALU_ADD;

    eval_and_dump();
    for (int reset_iter = 0; reset_iter < 8; ++reset_iter) {
    dut->clk = static_cast<uint8_t>(reset_iter & 1);
    eval_and_dump();

    dut->rst_n = 0;
    expected_result = 0;
    eval_and_dump();

    check("asynchronous reset stress");

    dut->rst_n = 1;
    eval_and_dump();
}

    dut->rst_n = 0;
    expected_result = 0;

    eval_and_dump();
    check("initial asynchronous reset");

    dut->clk = 1;
    eval_and_dump();

    dut->clk = 0;
    eval_and_dump();

    dut->rst_n = 1;
    eval_and_dump();

    apply_and_check(
        1, 0, 0xff, 0x01, ALU_ADD,
        "ADD unsigned wrap"
    );

    apply_and_check(
        1, 0, 0x7f, 0x01, ALU_ADD,
        "ADD signed wrap"
    );

    apply_and_check(
        1, 0, 0x00, 0x01, ALU_SUB,
        "SUB unsigned wrap"
    );

    apply_and_check(
        1, 0, 0x01, 0x01, ALU_SUB,
        "SUB zero"
    );

    apply_and_check(
        1, 0, 0x01, 0x07, ALU_SLL,
        "SLL by seven"
    );

    apply_and_check(
        1, 0, 0x01, 0x0f, ALU_SLL,
        "SLL masked shift amount"
    );

    apply_and_check(
        1, 0, 0x80, 0x07, ALU_SRL,
        "SRL by seven"
    );

    apply_and_check(
        1, 0, 0x80, 0x07, ALU_SRA,
        "SRA sign extension"
    );

    apply_and_check(
        1, 0, 0xf0, 0x02, ALU_SRA,
        "SRA negative by two"
    );

    apply_and_check(
        1, 0, 0x80, 0x7f, ALU_SLT,
        "SLT true"
    );

    apply_and_check(
        1, 0, 0x7f, 0x80, ALU_SLT,
        "SLT false"
    );

    apply_and_check(
        1, 0, 0x00, 0xff, ALU_SLTU,
        "SLTU true"
    );

    apply_and_check(
        1, 0, 0xff, 0x00, ALU_SLTU,
        "SLTU false"
    );

    apply_and_check(
        1, 0, 0xaa, 0x55, ALU_XOR,
        "XOR"
    );

    apply_and_check(
        1, 0, 0x80, 0x01, ALU_OR,
        "OR"
    );

    apply_and_check(
        1, 0, 0xf0, 0x0f, ALU_AND,
        "AND"
    );

    apply_and_check(
        0, 0, 0x12, 0x34, ALU_ADD,
        "enable hold"
    );

    apply_and_check(
        0, 1, 0x12, 0x34, ALU_ADD,
        "scan enable override"
    );

    for (const uint8_t ctrl : {
        uint8_t{0b1001},
        uint8_t{0b1010},
        uint8_t{0b1011},
        uint8_t{0b1100},
        uint8_t{0b1110},
        uint8_t{0b1111}
    }) {
        apply_and_check(
            1, 0, 0xff, 0xaa, ctrl,
            "reserved control"
        );
    }

    apply_and_check(
        1, 0, 0x12, 0x34, ALU_OR,
        "pre-reset state"
    );

    /*
     * Mid-cycle asynchronous reset.
     */
    dut->clk = 0;
    eval_and_dump();

    dut->rst_n = 0;
    expected_result = 0;

    eval_and_dump();
    check("mid-cycle asynchronous reset");

    dut->rst_n = 1;
    eval_and_dump();

    constexpr uint32_t seed = 0x1badf00d;

    std::mt19937 rng(seed);
    std::uniform_int_distribution<uint32_t> byte_dist(0, 255);
    std::uniform_int_distribution<uint32_t> ctrl_dist(0, 15);
    std::bernoulli_distribution en_dist(0.5);
    std::bernoulli_distribution scan_dist(0.03125);

    for (int i = 0; i < 10000; ++i) {
        apply_and_check(
            static_cast<uint8_t>(en_dist(rng)),
            static_cast<uint8_t>(scan_dist(rng)),
            static_cast<uint8_t>(byte_dist(rng)),
            static_cast<uint8_t>(byte_dist(rng)),
            static_cast<uint8_t>(ctrl_dist(rng)),
            "deterministic random regression"
        );
    }

    VerilatedCov::write("coverage_riscv_v5.dat");

    dut->final();
    trace->close();

    std::cout
        << "Verilator tests=" << tests
        << " errors=" << errors
        << " seed=0x" << std::hex << seed
        << std::dec << '\n';

    if (errors == 0) {
        std::cout
            << "VERILATOR RISC-V ALU VERIFICATION PASSED\n";
    }

    return errors == 0 ? 0 : 1;
}
