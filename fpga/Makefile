PROGRAM ?= render_zero

# Tang Nano 9K: Gowin GW1NR-LV9QN88PC6/I5, GW1N-9C family, 27 MHz.
DEVICE ?= GW1NR-LV9QN88PC6/I5
FAMILY ?= GW1N-9C
CST    ?= tang_nano_9k.cst

# Explicit implementation RTL only. Golden models and testbenches live under tb/.
# -noalu keeps ordinary binary peripheral counters in LUTs; the standalone
# ternary LUT is ALU-free with or without this option.
SYNTH_RTL := \
	../rtl/ternary_full_adder_lut.v \
	../rtl/ternary_full_adder.v \
	../rtl/rbns_alu_24trit.v \
	../rtl/ga_multiply.v \
	../rtl/trojan_trap_monitor.v \
	../rtl/top.v

all: $(PROGRAM).fs

$(PROGRAM).json: $(SYNTH_RTL)
	yosys -q -p "read_verilog -sv $(SYNTH_RTL); synth_gowin -noalu -top top -json $(PROGRAM).json"

$(PROGRAM)_pnr.json: $(PROGRAM).json $(CST)
	nextpnr-himbaechel -r --json $(PROGRAM).json --write $(PROGRAM)_pnr.json \
		--freq 27 --vopt family=$(FAMILY) --vopt cst=$(CST) --device $(DEVICE)

$(PROGRAM).fs: $(PROGRAM)_pnr.json
	gowin_pack -d $(FAMILY) -o $(PROGRAM).fs $(PROGRAM)_pnr.json

sim:
	iverilog -g2012 -Wall -o sim_build.vvp $(SYNTH_RTL) ../sim/tb_top.v
	vvp sim_build.vvp

flash: $(PROGRAM).fs
	sudo openFPGALoader --ftdi-serial $(SERIAL) $(PROGRAM).fs

clean:
	rm -f *.json *.fs *.vvp sim_build.vvp
