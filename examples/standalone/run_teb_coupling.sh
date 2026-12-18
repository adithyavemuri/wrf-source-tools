#!/usr/bin/env bash
# Audit the opt-in single-layer TEB coupling, without modifying or running WRF.
# Requires a WRF-Research checkout containing the TEB module; stock WRF does not.
# Usage: bash run_teb_coupling.sh WRF_SOURCE NEW_OR_EXISTING_RESULTS_DIRECTORY
set -Eeuo pipefail
if (($# != 2)); then
  printf 'Usage: bash %s WRF_SOURCE RESULTS_DIRECTORY\n' "$0" >&2
  exit 2
fi
EXAMPLE_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd -P)"
PROJECT_DIR="$(cd -- "$EXAMPLE_DIR/../.." && pwd -P)"
export PYTHONPATH="$PROJECT_DIR/src${PYTHONPATH:+:$PYTHONPATH}"
mkdir -p "$2"
python3 -m wrf_source_tools extract --wrf "$1" \
  --path phys/module_sf_teb.F \
  --path phys/module_sf_noahdrv.F \
  --path phys/module_surface_driver.F \
  --path phys/module_physics_init.F \
  --path phys/noahmp/drivers/wrf/module_sf_noahmpdrv.F \
  --path phys/noahmp/src/module_sf_noahmplsm.F \
  --path phys/module_sf_sfcdiags.F \
  --output "$2/fortran-index.json"

# These are source-filter assumptions, not proof of runtime execution.
for lsm in 2 4; do
  entry=TEB
  if ((lsm == 2)); then entry=lsm; fi
  python3 -m wrf_source_tools graph --index "$2/fortran-index.json" \
    --scheme "TEB-LSM-$lsm" --root surface_driver \
    --root-path phys/module_surface_driver.F --entry "$entry" \
    --set sf_urban_physics=4 --set sf_surface_physics="$lsm" \
    --set lsmscheme=2 --set noahmpscheme=4 --max-depth 4 \
    --output-prefix "$2/teb-lsm-$lsm"
done
printf 'Open teb-lsm-2.svg / teb-lsm-4.svg. JSON includes ordered actual/formal arguments.\n'
printf 'Preprocessor branches and unresolved symbols need compiler/runtime checks as well.\n'
