# Cadence Genus(TM) Synthesis Solution, Version 22.17-s071_1, built Sep 12 2024 12:37:05

# Date: Tue Dec 15 16:20:21 2026
# Host: LSE-prof (x86_64 w/Linux 4.18.0-553.137.1.el8_10.x86_64) (4cores*8cpus*1physical cpu*Intel(R) Core(TM) i7-3770 CPU @ 3.40GHz 8192KB)
# OS:   Rocky Linux release 8.10 (Green Obsidian)

source genus_script.tcl
(cd synth/case2 && genus -f genus_script.tcl -log base.log)
(cd synth/case3 && genus -f genus_script.tcl -log base.log)
exit
