# ============================================================================
# Timing Constraints (SDC) for Asynchronous Processing System
# Target Device: Cyclone IV E
# ============================================================================

# 1. Define Primary Clocks
create_clock -name clk_fast -period 10.000 [get_ports clk_fast]
create_clock -name clk_slow -period 100.000 [get_ports clk_slow]

# 2. Derive Clock Uncertainty
derive_clock_uncertainty

# 3. Asynchronous Clock Domain Crossing (CDC)
set_clock_groups -asynchronous \
    -group [get_clocks clk_fast] \
    -group [get_clocks clk_slow]