export DESIGN_NICKNAME = RV32I_pipelined
export DESIGN_NAME     = p_RV32I
export PLATFORM        = nangate45

export VERILOG_FILES = $(sort $(wildcard $(DESIGN_HOME)/src/$(DESIGN_NICKNAME)/*.v))
export SDC_FILE      = $(DESIGN_HOME)/$(PLATFORM)/$(DESIGN_NICKNAME)/constraint.sdc

export CORE_UTILIZATION       = 40
export PLACE_DENSITY_LB_ADDON = 0.20
