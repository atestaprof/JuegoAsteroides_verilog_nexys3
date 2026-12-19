#!/usr/bin/env bash
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
REPO_ROOT="$(cd "${SCRIPT_DIR}/.." && pwd)"
cd "${REPO_ROOT}"

# Cargar entorno Xilinx ISE 14.7
set +u
source /opt/Xilinx/14.7/ISE_DS/settings64.sh
set -u

PART="xc6slx16-3-csg324"
PART_NGD="xc6slx16-csg324-3"
TOP="top_nexys3"

mkdir -p build/xst_tmp build/_ngo

# Generar lista de fuentes Verilog (.prj) excluyendo back_rom2_bb.v y testbench/
: > build/${TOP}.prj
for f in *.v; do
	if [ "$f" = "back_rom2_bb.v" ]; then
		continue
	fi
	echo "verilog work \"${f}\"" >> "build/${TOP}.prj"
done

# Archivo de comandos XST
cat > "build/${TOP}.xst" <<EOF
set -tmpdir "build/xst_tmp"
set -xsthdpdir "build/xst_tmp"
run
-ifn build/${TOP}.prj
-ifmt mixed
-ofn build/${TOP}
-ofmt NGC
-p ${PART}
-top ${TOP}
-opt_mode Speed
-opt_level 1
-iuc NO
-keep_hierarchy No
-netlist_hierarchy As_Optimized
-rtlview Yes
-glob_opt AllClockNets
-read_cores YES
-write_timing_constraints NO
-cross_clock_analysis NO
-hierarchy_separator /
-bus_delimiter <>
-case Maintain
-slice_utilization_ratio 100
-bram_utilization_ratio 100
-dsp_utilization_ratio 100
-lc Auto
-reduce_control_sets Auto
-fsm_extract YES -fsm_encoding Auto
-safe_implementation No
-fsm_style LUT
-ram_extract Yes
-ram_style Auto
-rom_extract Yes
-rom_style Auto
-auto_bram_packing NO
-resource_sharing YES
-async_to_sync NO
-shreg_min_size 2
-use_dsp48 Auto
-iobuf YES
-max_fanout 100000
-bufg 16
-register_duplication YES
-register_balancing No
-optimize_primitives NO
-use_clock_enable Auto
-use_sync_set Auto
-use_sync_reset Auto
-iob Auto
-equivalent_register_removal YES
-slice_utilization_ratio_maxmargin 5
EOF

echo "=== [1/6] XST Synthesis ==="
xst -intstyle ise -ifn "build/${TOP}.xst" -ofn "build/${TOP}.syr"

echo "=== [2/6] NGDBuild ==="
ngdbuild -intstyle ise -dd build/_ngo -nt timestamp -uc ucf/nexys3.ucf -p "${PART_NGD}" "build/${TOP}.ngc" "build/${TOP}.ngd"

echo "=== [3/6] MAP ==="
map -intstyle ise -p "${PART_NGD}" -w -logic_opt off -ol high -t 1 -xt 0 -register_duplication off -r 4 -global_opt off -mt off -ir off -pr off -lc off -power off -o "build/${TOP}_map.ncd" "build/${TOP}.ngd" "build/${TOP}.pcf"

echo "=== [4/6] PAR ==="
par -w -intstyle ise -ol high -mt off "build/${TOP}_map.ncd" "build/${TOP}.ncd" "build/${TOP}.pcf"

echo "=== [5/6] TRCE Static Timing ==="
trce -intstyle ise -v 3 -s 3 -n 3 -fastpaths -xml "build/${TOP}.twx" "build/${TOP}.ncd" -o "build/${TOP}.twr" "build/${TOP}.pcf"

echo "=== [6/6] BitGen ==="
bitgen -intstyle ise -w -g StartupClk:Cclk "build/${TOP}.ncd" "build/${TOP}.bit" "build/${TOP}.pcf"

echo "=== Compilación completada: build/${TOP}.bit ==="
ls -lh "build/${TOP}.bit"
