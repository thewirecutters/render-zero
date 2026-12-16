PROGRAM ?= render_zero
BOARD   ?= tangnano9k

ifeq ($(BOARD),tangnano20k)
    DEVICE = GW2AR-LV18QN88C8/I7
    FAMILY = GW2A-18C
    CST    = tangnano20k.cst
else
    DEVICE = GW1NR-LV9QN88PC6/I5
    FAMILY = GW1N-9C
    CST    = tang_nano_9k.cst
endif

all: $(PROGRAM).fs

$(PROGRAM).json: ../rtl/*.v
	yosys -q -p "synth_gowin -top top -json $(PROGRAM).json -family gw2a" ../rtl/*.v

$(PROGRAM)_pnr.json: $(PROGRAM).json $(CST)
	nextpnr-himbaechel -r --json $(PROGRAM).json --write $(PROGRAM)_pnr.json \
		--freq 27 --vopt family=$(FAMILY) --vopt cst=$(CST) --device $(DEVICE)

$(PROGRAM).fs: $(PROGRAM)_pnr.json
	gowin_pack -d $(FAMILY) -o $(PROGRAM).fs $(PROGRAM)_pnr.json

sim:
	iverilog -g2005 -o sim_build.vvp ../rtl/*.v ../sim/tb_top.v
	vvp sim_build.vvp

flash: $(PROGRAM).fs
	sudo openFPGALoader --ftdi-serial $(SERIAL) $(PROGRAM).fs

clean:
	rm -f *.json *.fs *.vvp
