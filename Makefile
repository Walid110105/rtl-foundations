# Makefile — "make all" rejoue tout le TP 0 (lint + 3 simulations)
VFLAGS = --binary --timing --trace-fst -Irtl

.PHONY: all lint sim-counter sim-shift sim-debounce wave clean
all: lint sim-counter sim-shift sim-debounce

lint:
	verilator --lint-only -Wall rtl/counter_param.sv
	verilator --lint-only -Wall rtl/shift_reg.sv
	verilator --lint-only -Wall rtl/debounce_fsm.sv

sim-counter:
	verilator $(VFLAGS) tb/tb_counter_param.sv rtl/counter_param.sv \
	  --top-module tb_counter_param -o sim_counter
	./obj_dir/sim_counter

sim-shift:
	verilator $(VFLAGS) tb/tb_shift_reg.sv rtl/shift_reg.sv \
	  --top-module tb_shift_reg -o sim_shift
	./obj_dir/sim_shift

sim-debounce:
	verilator $(VFLAGS) tb/tb_debounce_fsm.sv rtl/debounce_fsm.sv \
	  --top-module tb_debounce_fsm -o sim_debounce
	./obj_dir/sim_debounce

wave:
	gtkwave counter.fst &

clean:
	rm -rf obj_dir *.fst
