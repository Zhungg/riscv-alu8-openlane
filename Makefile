.RECIPEPREFIX := >

RTL := \
	rtl/units/alu_addsub_unit.sv \
	rtl/units/alu_logic_unit.sv \
	rtl/units/alu_shift_unit.sv \
	rtl/units/alu_bitmanip_unit.sv \
	rtl/units/alu_compare_unit.sv \
	rtl/alu_core.sv \
	rtl/alu_8bit.sv

RTL_TB := tb/tb_alu_8bit.sv
VERILATOR_TB := tb/tb_alu_8bit_verilator.cpp

BUILD := build
IMAGE ?= ghcr.io/efabless/openlane2:2.3.10
PDK_ROOT ?= $(HOME)/.volare

.PHONY: all lint rtl verilator coverage openlane clean

all: rtl verilator

lint:
>verilator --lint-only \
>	--top-module alu_8bit \
>	-Wall \
>	$(RTL)

rtl:
>mkdir -p $(BUILD)
>iverilog -g2012 -Wall \
>	-s tb_alu_8bit \
>	-o $(BUILD)/alu_rtl_sim \
>	$(RTL) \
>	$(RTL_TB)
>vvp $(BUILD)/alu_rtl_sim

verilator:
>mkdir -p $(BUILD)/obj_dir
>verilator --cc --exe --build \
>	--trace \
>	--coverage \
>	-Wall \
>	-Wno-fatal \
>	--top-module alu_8bit \
>	--Mdir $(BUILD)/obj_dir \
>	$(RTL) \
>	$(VERILATOR_TB)
>$(BUILD)/obj_dir/Valu_8bit

coverage: verilator
>verilator_coverage \
>	--annotate $(BUILD)/coverage_report \
>	coverage_riscv_v5.dat

openlane:
>docker run --rm \
>	-v $(CURDIR):/work \
>	-v $(PDK_ROOT):$(PDK_ROOT) \
>	-e PDK_ROOT=$(PDK_ROOT) \
>	-e PDK=sky130A \
>	-w /work \
>	$(IMAGE) \
>	openlane --pdk sky130A openlane/config.json

clean:
>rm -rf $(BUILD)
>rm -f coverage_riscv_v5.dat
>rm -f alu_rtl_riscv_v5.vcd
>rm -f alu_verilator_riscv_v5.vcd
