create_clock -name CLK -period 10 -waveform {0 5} [get_ports {clk}] 

set_clock_uncertainty 1 [get_clocks {CLK}]

set_clock_transition 1 [get_clocks {CLK}]

set_clock_latency -source 0.5 [get_clocks {CLK}]
set_clock_latency 0.3 [get_clocks {CLK}]

set_input_delay 3 -clock CLK [get_ports {rst we ADDR_INST[*] Instrucoes[*]}]

set_output_delay 3 -clock CLK [get_ports {dado[*]}]

set_load -pin_load 0.04 [get_ports {dado[*]}]

set_input_transition -min 0.1 [get_ports {rst we ADDR_INST[*] Instrucoes[*]}]

set_input_transition -max 1 [get_ports {rst we ADDR_INST[*] Instrucoes[*]}]

