# mrsi-downsampling-tools

MATLAB tools for downsampling, aligning, and analysing MRSI (Magnetic Resonance Spectroscopic Imaging) volumes and tissue segmentations.

## Purpose

This repository provides a reproducible workflow for:
- Resampling MRSI and tissue segmentation volumes to a common grid
- Applying tissue probability thresholds and binary masks
- Computing tissue composition within regions of interest (ROIs)
- Exporting results for further analysis

## Workflow

1. **Input loading**: Load MRSI and tissue segmentation NIfTI files.
2. **Resampling**: Resample all volumes to a common reference grid using the Medical Imaging Toolbox.
3. **Masking**: Apply thresholds to generate binary masks and compute their intersection.
4. **Tissue composition**: Sample tissue probabilities within the ROI and normalise fractions.
5. **Output**: Save processed volumes, masks, summary CSVs, and diagnostic plots.

## Inputs

- MRSI volume (`.nii`)
- Tissue segmentation masks (`.nii`): e.g., GM, WM, CSF, subcortical GM
- ROI mask (`.nii`)
- All inputs should be in NIfTI format and spatially coregistered.

## Outputs

- Resampled MRSI and mask volumes (`.nii`)
- Intersection mask (`.nii`)
- Tissue composition table (`.csv`)
- Diagnostic bar plots (`.png`)
- All outputs are saved in a timestamped results folder.

## Usage

Open MATLAB, set your working directory, and run:

```matlab
DS_FINAL
```

Edit the input file paths and parameters at the top of `DS_FINAL.m` as needed.
