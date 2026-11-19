VERILATOR  = verilator
VFLAGS     = --binary --timing --timescale 1ns/1ps -Wall
RTL_COMMON = $(wildcard rtl/common/*.sv)

# Usage: make test-<module>   e.g.  make test-branch_cmp
test-%:
	mkdir -p build/$*
	$(VERILATOR) $(VFLAGS) --top-module $*_tb -Mdir build/$* $(RTL_COMMON) tb/$*_tb.sv
	./build/$*/V$*_tb

clean:
	rm -rf build obj_dir

.PHONY: clean
