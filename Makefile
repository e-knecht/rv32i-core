VERILATOR  = verilator
VFLAGS     = --binary --timing --timescale 1ns/1ps -Wall
RTL_PKGS   = $(wildcard rtl/common/*_pkg.sv)
RTL_COMMON = $(filter-out $(RTL_PKGS), $(wildcard rtl/common/*.sv))
RTL_SINGLE = $(wildcard rtl/single/*.sv)

# Usage: make test-<module>   e.g.  make test-branch_cmp
test-%:
	mkdir -p build/$*
	$(VERILATOR) $(VFLAGS) --top-module $*_tb -Mdir build/$* $(RTL_PKGS) $(RTL_COMMON) $(RTL_SINGLE) tb/$*_tb.sv
	./build/$*/V$*_tb
lint-%:
	$(VERILATOR) --lint-only -Wall --top-module $* $(RTL_PKGS) $(RTL_COMMON) $(RTL_SINGLE)
clean:
	rm -rf build obj_dir

.PHONY: clean
