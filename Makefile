SIM ?= icarus
TOPLEVEL_LANG ?= verilog

# Verilog source files
VERILOG_SOURCES += $(PWD)/ADAU1761_sequencer.v
VERILOG_SOURCES += $(PWD)/i2c_top.v
VERILOG_SOURCES += $(PWD)/i2c_clk.v

# The Verilog top-level module name
TOPLEVEL = ADAU1761_sequencer

# The Python test file name (without .py)
MODULE = ADAU1761_sequencer_test

# Export waves for gtkwave
WAVES = 1

# Include the cocotb makefiles
include $(shell cocotb-config --makefiles)/Makefile.sim
