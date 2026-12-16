# Examples

## Supported starting points

- `standalone/run_sample_demo.sh` runs entirely on the included miniature
  WRF-like source fixture. Start here.
- `standalone/run_real_mynn.sh /path/to/WRF` indexes a real WRF checkout and
  produces a MYNN direct-call graph.
- `standalone/run_scheme_graph.sh` is a reusable wrapper accepting a WRF path,
  scheme root, entry, variable, and configuration values.
- `standalone/run_surface_revised_mm5.sh` demonstrates a surface-layer graph.
- `standalone/run_cumulus_kf.sh` demonstrates a cumulus graph.
- `bash standalone/run_ncar_3dpbl.sh /path/to/NCAR-enabled-WRF [OUTPUT]`
  audits the NCAR flux/mixing chain and extracts its original taper/length
  assignments. It includes new modules without requiring Git staging.

All these examples run only deterministic source-analysis operations. They
do not modify, compile or run WRF. The NCAR example requires that closure to
already exist in the supplied source tree.

For an NCAR–MAV research checkout, run
`bash examples/standalone/run_ncar_mav.sh /path/to/WRF /path/to/NEW-evidence`.
It traces the physical MAV source rates into the shared mass/A-to-C mapper,
including the actual `2.*wind_se` argument, and saves assignment/source spans.
The graph is static evidence, not proof of timestep placement, MPI correctness
or energy conservation; compiled and real-case tests remain necessary.

## Advanced regression scripts

The remaining scripts exercise narrower capabilities against the locally
tested WRF 4.7.1 checkout: SMS-3DTKE assignment extraction and the surface-layer
implementation comparator. Their numeric assertions are version-specific test
oracles, not universal scientific facts.
