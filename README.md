# mrsi-downsampling-tools

MATLAB utilities for MRSI downsampling, voxel grid alignment, and tissue mask processing.

## Overview

This repository provides scripts for working with downsampled MRSI volumes and tissue segmentations (GM, WM, CSF), including:

- Spatial resampling
- Voxel grid alignment
- Tissue mask handling
- Downsampling pipelines for MRSI workflows

## Main file

- `DS_FINAL.m` — main script for downsampling and processing MRSI volumes

## Inputs

Expected inputs include:

- MRSI volumes (`.nii`)
- Tissue masks (GM, WM, CSF)
- Preprocessed spatial grids

## Outputs

- Downsampled volumes
- Aligned masks
- Intermediate processing outputs

## Usage

```matlab
DS_FINAL
AUTHOR FESTUS M SLADE
