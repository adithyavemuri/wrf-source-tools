#!/usr/bin/env bash
# Offline source evidence only: does not build, modify or execute WRF.
# bash examples/standalone/run_ncar_mav.sh /path/to/WRF /path/to/NEW-evidence
set -Eeuo pipefail
if (($# != 2)); then
  printf 'Usage: %s WRF_SOURCE NEW_OUTPUT_DIRECTORY\n' "$0" >&2
  exit 2
fi
project=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/../.." && pwd -P)
source_root=$(cd -- "$1" && pwd -P)
output=$2
if [[ -e "$output" ]]; then
  printf 'Choose a new output directory: %s\n' "$output" >&2
  exit 2
fi
mkdir -p "$output"
export PYTHONPATH="$project/src${PYTHONPATH:+:$PYTHONPATH}"
python3 -m wrf_source_tools extract --wrf "$source_root" \
  --path dyn_em/module_first_rk_step_part1.F \
  --path dyn_em/module_first_rk_step_part2.F \
  --path dyn_em/module_pbl3d.F --path dyn_em/module_pbl3d_my.F \
  --path phys/module_wind_mav.F --path phys/module_wind_fitch.F \
  --output "$output/fortran-index.json"
python3 -m wrf_source_tools graph --index "$output/fortran-index.json" \
  --scheme NCAR-MAV --root first_rk_step_part1 \
  --root-path dyn_em/module_first_rk_step_part1.F \
  --entry mav_sms_sources --entry add_fitch_sms_tendencies \
  --set pbl3d_opt=1 --set windfarm_opt=2 --set windfarm_sms=0 \
  --set windfarm_mav_global=1 --set bl_pbl_physics=0 \
  --variable q_sq_prog_tend --max-depth 7 --output-prefix "$output/ncar-mav"
python3 -m wrf_source_tools equations --index "$output/fortran-index.json" \
  --graph "$output/ncar-mav.json" --source-root "$source_root" \
  --variable su --variable sv --variable se --variable ru --variable rv --variable re \
  --variable tke --variable tke_wk --variable du_wk --variable dv_wk \
  --procedure mav_sms_sources --procedure add_fitch_sms_tendencies \
  --procedure dragforce_mav --procedure cal_power_wrf_tend \
  --output-prefix "$output/source-accounting"
printf 'Open %s/ncar-mav.svg and %s/source-accounting.md\n' "$output" "$output"
printf 'Selectors are declared assumptions; lexical evidence does not establish runtime coverage or physical correctness.\n'
