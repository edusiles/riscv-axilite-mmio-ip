create_clock -name CLK -period 20 -waveform {0 10} [get_ports {clk}] 

set_clock_uncertainty 2 [get_clocks {CLK}]

set_clock_transition 2 [get_clocks {CLK}]

set_clock_latency -source 1 [get_clocks {CLK}]
set_clock_latency 0.6 [get_clocks {CLK}]

set_input_delay 6 -clock CLK [get_ports {rst we ADDR_INST[*] Instrucoes[*]}]

set_output_delay 6 -clock CLK [get_ports {dado[*]}]

set_load -pin_load 0.04 [get_ports {dado[*]}]

set_input_transition -min 0.2 [get_ports {rst we ADDR_INST[*] Instrucoes[*]}]

set_input_transition -max 2 [get_ports {rst we ADDR_INST[*] Instrucoes[*]}]

