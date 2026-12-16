#!/usr/bin/env bash
# Inspect an NCAR-enabled WRF checkout. This does not compile or run WRF.
# Usage: bash run_ncar_3dpbl.sh /path/to/WRF [/path/to/output-directory]
set -Eeuo pipefail

if (($# < 1 || $# > 2)); then
  printf 'Usage: bash %s WRF_SOURCE [OUTPUT_DIRECTORY]\n' "$0" >&2
  exit 2
fi

readonly EXAMPLE_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd -P)"
readonly PROJECT_DIR="$(cd -- "$EXAMPLE_DIR/../.." && pwd -P)"
readonly WRF_SOURCE="$(cd -- "$1" && pwd -P)"
readonly OUTPUT_DIR="${2:-$PROJECT_DIR/generated/ncar-3dpbl}"
export PYTHONPATH="$PROJECT_DIR/src${PYTHONPATH:+:$PYTHONPATH}"
mkdir -p "$OUTPUT_DIR"

# Explicit files keep this review small and include new modules even before
# they are staged in Git. Missing files are errors, never silently skipped.
source_files=(
  dyn_em/solve_em.F
  dyn_em/start_em.F
  dyn_em/module_first_rk_step_part1.F
  dyn_em/module_first_rk_step_part2.F
  dyn_em/module_pbl3d.F
  dyn_em/module_pbl3d_my.F
  dyn_em/module_em.F
  dyn_em/module_advect_em.F
  dyn_em/module_diffusion_em.F
  dyn_em/module_big_step_utilities_em.F
  share/module_bc.F
  share/module_model_constants.F
  share/module_check_a_mundo.F
  share/mediation_integrate.F
  phys/module_pbl_driver.F
  phys/module_wind_fitch.F
)
extract=(python3 -m wrf_source_tools extract --wrf "$WRF_SOURCE" --output "$OUTPUT_DIR/fortran-index.json")
for source_file in "${source_files[@]}"; do
  if [[ ! -f "$WRF_SOURCE/$source_file" ]]; then
    printf 'Missing source: %s\nThis example needs an NCAR-enabled WRF checkout; it does not install the closure.\n' "$source_file" >&2
    exit 2
  fi
  extract+=(--path "$source_file")
done
"${extract[@]}"

# Edit these selectors to inspect another NCAR configuration. These are
# assumptions used for source filtering, not evidence that a branch executed.
python3 -m wrf_source_tools graph \
  --index "$OUTPUT_DIR/fortran-index.json" \
  --scheme NCAR-3DPBL \
  --root first_rk_step_part2 \
  --root-path dyn_em/module_first_rk_step_part2.F \
  --entry Calc_turb_fluxes_driver \
  --entry Vertical_turb_mix \
  --entry Horizontal_turb_mix \
  --set bl_pbl_physics=0 \
  --set pbl3d_opt=1 \
  --set pbl3d_prog=1 \
  --set pbl3d_scalar_mix=0 \
  --set windfarm_opt=0 \
  --max-depth 8 \
  --output-prefix "$OUTPUT_DIR/ncar-3dpbl"

# Show exactly where NCAR computes the original taper and applies it to its
# length scales. This extracts equations; it does not validate their physics.
python3 -m wrf_source_tools equations \
  --index "$OUTPUT_DIR/fortran-index.json" \
  --graph "$OUTPUT_DIR/ncar-3dpbl.json" \
  --source-root "$WRF_SOURCE" \
  --variable Psig_bl --variable l_master --variable l_boulac \
  --procedure Calc_scale_aware --procedure Make_scale_aware \
  --output-prefix "$OUTPUT_DIR/ncar-taper-evidence"

printf '\nOpen these results:\n  %s/ncar-3dpbl.svg\n  %s/ncar-taper-evidence.md\n' "$OUTPUT_DIR" "$OUTPUT_DIR"
printf 'JSON files contain source spans, hashes and argument mappings. No WRF files were changed.\n'
