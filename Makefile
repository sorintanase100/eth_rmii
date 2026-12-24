.PHONY: sim clean

BUILD_DIR := build
TB := ethernet_core_tb

sim:
	mkdir -p $(BUILD_DIR)
	iverilog -g2012 -s $(TB) \
		-I rtl/verilog \
		-o $(BUILD_DIR)/$(TB).vvp \
		rtl/verilog/endian_switch.v \
		rtl/verilog/eth_header_gen.v \
		rtl/verilog/crc_gen.v \
		rtl/tb/$(TB).v
	vvp $(BUILD_DIR)/$(TB).vvp

clean:
	rm -rf $(BUILD_DIR)
