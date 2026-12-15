
create_clock -name CLK -period 30 -waveform {0 15} [get_ports {clk}] 


set_clock_uncertainty 3 [get_clocks {CLK}]

set_clock_transition 3 [get_clocks {CLK}]

set_clock_latency -source 1.5 [get_clocks {CLK}]
set_clock_latency 0.9 [get_clocks {CLK}]

set_input_delay 9 -clock CLK [get_ports {rst we ADDR_INST[*] Instrucoes[*]}]

set_output_delay 9 -clock CLK [get_ports {dado[*]}]

set_load -pin_load 0.04 [get_ports {dado[*]}]

set_input_transition -min 0.3 [get_ports {rst we ADDR_INST[*] Instrucoes[*]}]

set_input_transition -max 3 [get_ports {rst we ADDR_INST[*] Instrucoes[*]}]
