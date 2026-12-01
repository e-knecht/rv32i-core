VERILATOR  = verilator
VFLAGS     = --binary --timing --timescale 1ns/1ps -Wall
RTL_PKGS   = $(wildcard rtl/common/*_pkg.sv)
RTL_COMMON = $(filter-out $(RTL_PKGS), $(wildcard rtl/common/*.sv))
RTL_SINGLE = $(wildcard rtl/single/*.sv)
RV_PREFIX = riscv64-unknown-elf-
RV_FLAGS  = -march=rv32i -mabi=ilp32 -nostdlib -Ttext=0

# Usage: make test-<module>   e.g.  make test-branch_cmp
build-%:
	mkdir -p build/$*
	$(VERILATOR) $(VFLAGS) --top-module $*_tb -Mdir build/$* $(RTL_PKGS) $(RTL_COMMON) $(RTL_SINGLE) tb/$*_tb.sv
test-%:
	./build/$*/V$*_tb
# Usage: make lint-<module>   e.g.  make lint-branch_cmp
lint-%:
	$(VERILATOR) --lint-only -Wall --top-module $* $(RTL_PKGS) $(RTL_COMMON) $(RTL_SINGLE)
clean:
	rm -rf build obj_dir

# Usage: make sw/smoke.hex   (builds the hex image from sw/smoke.S)
sw/%.hex: sw/%.S
	$(RV_PREFIX)gcc $(RV_FLAGS) -o sw/$*.elf $<
	$(RV_PREFIX)objcopy -O binary sw/$*.elf sw/$*.bin
	od -An -tx4 -v -w4 sw/$*.bin | tr -d ' ' > $@

build/tests/%.hex: third_party/riscv-tests/isa/rv32ui/%.S
	$(RV_PREFIX)gcc $(RV_FLAGS) -o build/tests/$*.elf $<
	$(RV_PREFIX)objcopy -O binary build/tests/$*.elf build/tests/$*.bin
	od -An -tx4 -v -w4 build/tests/$*.bin | tr -d ' ' > $@

.PHONY: clean
