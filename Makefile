IVERILOG = iverilog -Wall
VVP      = vvp
YOSYS    = yosys

RTL_CORE  = rtl/ro_puf_core.v
RTL_PUF   = rtl/ring_oscillator.v $(RTL_CORE) rtl/ro_puf_top.v
RTL_VAULT = $(RTL_PUF) rtl/puf_stabilizer.v rtl/rot_vault.v
RTL_TOP   = $(RTL_VAULT) rtl/rot_apb_wrapper.v

.PHONY: all sim test synth clean

all: sim

sim:
	$(IVERILOG) -o apb_sim $(RTL_TOP) tb/tb_rot_apb_wrapper.v
	$(VVP) apb_sim

test:
	$(IVERILOG) -o core_sim $(RTL_CORE) tb/tb_ropuf_core.v
	$(VVP) core_sim
	$(IVERILOG) -o puf_top_sim $(RTL_PUF) tb/tb_ro_puf_top.v
	$(VVP) puf_top_sim
	$(IVERILOG) -o stab_sim rtl/puf_stabilizer.v tb/tb_puf_stabilizer.v
	$(VVP) stab_sim
	$(IVERILOG) -o vault_sim $(RTL_VAULT) tb/tb_rot_vault.v
	$(VVP) vault_sim
	$(IVERILOG) -o apb_sim $(RTL_TOP) tb/tb_rot_apb_wrapper.v
	$(VVP) apb_sim

synth:
	$(YOSYS) -l synth.log -s synth.ys

clean:
	rm -f *_sim *.vcd synth.log rot_apb_synth.v

