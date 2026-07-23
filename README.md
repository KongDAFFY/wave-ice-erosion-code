# Wave-Induced Ice Erosion — Laboratory Analysis Code

[![DOI](https://zenodo.org/badge/DOI/10.5281/zenodo.21512504.svg)](https://doi.org/10.5281/zenodo.21512504)

Companion code and processed data for:

> **Theoretical development of an operational wave-induced ice erosion model through laboratory experiments**
> Preprint: arXiv:2607.20118 \[physics.flu-dyn\]

The repository contains the MATLAB analysis chain used in the paper: extraction and digitisation of ice-front profiles from laboratory video, temperature-record processing, the friction-coefficient derivation, and the comparison of the modified White (1980) melt-rate formulation against the wave-flume measurements (Caen, M2C CNRS UMR 6143).

## Repository structure

```
comparison/
  compare_theory_experiment.m   Main analysis script: theory vs experiment,
                                alpha calibration, produces the four
                                comparison figures of the paper
theory/
  compare_Cf_formulations.m     Friction coefficient Cf: exact Lambert-W
                                solution vs Jonsson's approximation vs
                                White's power law (paper Appendix A)
image_processing/
  step0_extract_frames.m        Extract frames from test videos
  step1_rectify_images.m        Projective rectification (interactive)
  step2_digitise_interface.m    Manual ice-front digitisation (interactive)
  step3_scale_pixels_to_cm.m    Pixel-to-cm scaling (interactive)
  step4_transform_to_xz.m       Transform to physical X-Z coordinates (interactive)
  step5_plot_interface_profiles.m  Plot digitised profiles
temperature/
  plot_temperature_records.m    iButton records; DeltaT definition figure
data/
  Test1_interface_in_XZ_coords.mat   Digitised ice-front profiles, Test 1
  Test2_interface_in_XZ_coords.mat   Digitised ice-front profiles, Test 2
  Test1_temperature.mat              iButton temperature record, Test 1
  Test2_temperature.mat              iButton temperature record, Test 2
```

## Quick start (reproducing the paper's comparison figures)

The digitised interface profiles and temperature records are included in
`data/`, so the main results can be reproduced without the raw videos:

1. Open MATLAB in `comparison/`.
2. Run `compare_theory_experiment.m`.

The script calibrates the velocity-scaling parameter alpha for each test
(reported values: 0.684 for Test 1, 0.612 for Test 2), prints the waterline
differences, and writes four vector PDF figures to `comparison/figures/`.

`temperature/plot_temperature_records.m` reproduces the temperature figures
and the DeltaT definition (T2 at the instant T3 crosses 0 °C).

`theory/compare_Cf_formulations.m` reproduces the friction-coefficient
comparison of Appendix A.

## Image-processing pipeline

The scripts in `image_processing/` document the full chain from raw video
to the digitised profiles stored in `data/`. Steps 1–4 are interactive
(corner picking, interface clicking, scale references, origin definition)
and require the raw video frames, which are not distributed here due to
size; they are available from the corresponding author on request.

Test-specific parameters are noted in each script header (reference lengths
for scaling; time-label offset for Test 2).

## Requirements

- MATLAB R2021b or later (tested)
- Image Processing Toolbox (`fitgeotrans`, `imwarp`, `imref2d`)
- Symbolic Math Toolbox (`lambertw`)

## Physical constants used throughout

| Parameter | Value |
|---|---|
| Ice roughness ks | 0.01 m |
| Prandtl number Pr | 13 |
| Kinematic viscosity nu | 1.3e-6 m²/s |
| Incidence angle phi | 0 |

## Citation

If you use this code or data, please cite the paper above and the archived
repository: https://doi.org/10.5281/zenodo.21512504

## License

MIT — see `LICENSE`.
