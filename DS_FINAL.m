% =========================================================================
% DS_FINAL.m
%
% Purpose:
%   Quantifies tissue composition within a region of interest (ROI) for
%   Magnetic Resonance Spectroscopic Imaging (MRSI) data, using tissue
%   segmentation masks and robust resampling/alignment.
%
% Inputs:
%   - MRSI volume (NIfTI, e.g. zoomMRSI_file)
%   - ROI mask (NIfTI, e.g. LO_mask_file)
%   - Tissue segmentation masks (NIfTI, e.g. GM, WM, CSF, subcortical GM)
%
% Outputs:
%   - Resampled MRSI and mask volumes (.nii)
%   - Intersection mask (.nii)
%   - Tissue composition table (.csv)
%   - Diagnostic bar plots (.png)
%   - All outputs saved in a timestamped results folder
%
% Workflow:
%   1. Load MRSI, ROI, and tissue segmentation NIfTI files.
%   2. Resample all volumes to the segmentation reference grid.
%   3. Threshold and binarise masks; compute intersection.
%   4. Sample and normalise tissue probabilities within the ROI.
%   5. Save processed volumes, masks, CSV summary, and diagnostic plots.
%
%   Edit input file paths and parameters below as needed.
% =========================================================================

clear; clc;

% ---------------------- Inputs ----------------------------------------
zoomMRSI_file = '/Users/u1982583/Documents/MRSI_fix/ds_zoomMRSI_resampled.nii';
LO_mask_file  = '/Users/u1982583/Documents/MRSI_fix/ds_new_LO_TO1_docker 1.nii';

seg_files = { ...
    '/Users/u1982583/Documents/MRSI_fix/ds_cortex_gm_2p5x20x2p5.nii'
    '/Users/u1982583/Documents/MRSI_fix/ds_wm_2p5x20x2p5.nii'
    '/Users/u1982583/Documents/MRSI_fix/ds_csf_2p5x20x2p5.nii'
    '/Users/u1982583/Documents/MRSI_fix/ds_subcort_gm_2p5x20x2p5.nii'
    };
tissue_names = {'Cortex_GM','WM','CSF','Subcort_GM'};

% Thresholds
ZOOM_THRESH   = 2.5;   % Zoom mask threshold, partial volume effects - removes the extra slice
LO_THRESH     = 0.01;  % LO mask threshold, partial volume 
TISSUE_THRESH = 0.33;  % Tissue probability cutoff, partial volume correction
timestamp     = datestr(now,'yyyymmdd_HHMMSS');

% ---------------------- Output folder ---------------------------------
base_dir = fileparts(zoomMRSI_file);
out_dir  = fullfile(base_dir, ['output_' timestamp]);
if ~exist(out_dir,'dir'), mkdir(out_dir); end

% ---------------------- Segmentation reference ------------------------
seg_info = niftiinfo(seg_files{1});
seg_size = seg_info.ImageSize;
seg_dims = seg_info.PixelDimensions;

fprintf('\n=== SEGMENTATION REFERENCE ===\n');
fprintf('Size: %s | VoxelDims: %s\n', mat2str(seg_size), mat2str(seg_dims));
disp(seg_info.Transform.T);

% ---------------------- Resample with MIT -----------------------------
mv_zoom = medicalVolume(zoomMRSI_file);
mv_seg  = medicalVolume(seg_files{1});
mv_lo   = medicalVolume(LO_mask_file);

Rseg = mv_seg.VolumeGeometry;  % reference geometry

% Resample Zoom
mv_zoom_resamp = resample(mv_zoom, Rseg);
zoom_resamp    = double(mv_zoom_resamp.Voxels);
zoom_bin       = zoom_resamp >= ZOOM_THRESH;

fprintf('\n=== ZOOMMRSI AFTER RESAMPLE (MIT) ===\n');
fprintf('Size: %s | Threshold=%.2f\n', mat2str(size(zoom_resamp)), ZOOM_THRESH);

% Resample LO
mv_lo_resamp = resample(mv_lo, Rseg);
LO_resamp    = double(mv_lo_resamp.Voxels);
LO_mask_bin  = LO_resamp >= LO_THRESH;

fprintf('\n=== LO AFTER RESAMPLE (MIT) ===\n');
fprintf('Size: %s | Threshold=%.2f | Range=[%.4f %.4f]\n', ...
    mat2str(size(LO_resamp)), LO_THRESH, min(LO_resamp(:)), max(LO_resamp(:)));

% ---------------------- Intersection ----------------------------------
mask_intersection = zoom_bin & LO_mask_bin;
[idx_x, idx_y, idx_z] = ind2sub(size(mask_intersection), find(mask_intersection));
Nvox = numel(idx_x);

% Total volumes
vol_seg  = prod(seg_size);
vol_zoom = nnz(zoom_bin);
vol_lo   = nnz(LO_mask_bin);

% Fractions
frac_seg  = 100 * Nvox / vol_seg;
frac_zoom = 100 * Nvox / vol_zoom;
frac_lo   = 100 * Nvox / vol_lo;

fprintf('\n=== INTERSECTION ===\n');
fprintf('Voxels: %d\n', Nvox);
fprintf('Fraction of segmentation space : %.3f %%\n', frac_seg);
fprintf('Fraction of Zoom mask          : %.3f %%\n', frac_zoom);
%fprintf('Fraction of LO mask            : %.3f %%\n', frac_lo);

% ---------------------- Save resampled ZoomMRSI and LO ----------------
zoom_resamp_file = fullfile(out_dir, ...
    ['zoomMRSI_resamp_MIT_thresh' strrep(num2str(ZOOM_THRESH),'.','p') '_' timestamp '.nii']);
zoom_info_out = seg_info; zoom_info_out.Datatype = 'double'; zoom_info_out.BitsPerPixel = 64;
niftiwrite(zoom_resamp, zoom_resamp_file, zoom_info_out);

LO_resamp_file = fullfile(out_dir, ...
    ['LOdocker_resamp_MIT_thresh' strrep(num2str(LO_THRESH),'.','p') '_' timestamp '.nii']);
LO_info_out = seg_info; LO_info_out.Datatype = 'double'; LO_info_out.BitsPerPixel = 64;
niftiwrite(LO_resamp, LO_resamp_file, LO_info_out);

fprintf('Zoom resampled saved : %s\n', zoom_resamp_file);
fprintf('LO resampled saved   : %s\n', LO_resamp_file);

% ---------------------- Save intersection mask ------------------------
out_mask_file = fullfile(out_dir, ...
    ['intersection_mask_MIT_zoom' strrep(num2str(ZOOM_THRESH),'.','p') ...
     '_lo' strrep(num2str(LO_THRESH),'.','p') ...
     '_tissue' strrep(num2str(TISSUE_THRESH),'.','p') '_' timestamp '.nii']);
mask_info = seg_info; mask_info.Datatype = 'uint8'; mask_info.BitsPerPixel = 8;
niftiwrite(uint8(mask_intersection), out_mask_file, mask_info);
fprintf('Intersection mask saved: %s\n', out_mask_file);

% ---------------------- Inspect mask in Command Window ----------------
fprintf('\n=== INTERSECTION MASK DIAGNOSTIC ===\n');
fprintf('Mask size: %s\n', mat2str(size(mask_intersection)));
fprintf('Nonzero voxels: %d\n', nnz(mask_intersection));
if Nvox > 0
    nshow = min(10, Nvox);
    disp(table(idx_x(1:nshow), idx_y(1:nshow), idx_z(1:nshow), ...
        'VariableNames', {'X','Y','Z'}));
else
    fprintf('Mask is empty.\n');
end

% ---------------------- Tissue probability sampling -------------------
raw_probs = zeros(Nvox,numel(seg_files));
for i = 1:numel(seg_files)
    s_vol  = double(niftiread(seg_files{i}));
    vals   = s_vol(mask_intersection);

    % Apply tissue threshold
    vals(vals < TISSUE_THRESH) = 0;
    raw_probs(:,i) = vals;
end

sums = sum(raw_probs,2);
norm_probs = zeros(size(raw_probs));
nz = sums>0; 
norm_probs(nz,:) = raw_probs(nz,:)./sums(nz);

% ---------------------- Save CSV --------------------------------------
vox_coords = [idx_x,idx_y,idx_z];
T = array2table([vox_coords,raw_probs,norm_probs], ...
    'VariableNames',[{'Dim1','Dim2','Dim3'}, strcat('Raw_',tissue_names), strcat('Norm_',tissue_names)]);
out_csv = fullfile(out_dir, ...
    ['tissue_probs_MIT_zoom' strrep(num2str(ZOOM_THRESH),'.','p') ...
     '_lo' strrep(num2str(LO_THRESH),'.','p') ...
     '_tissue' strrep(num2str(TISSUE_THRESH),'.','p') '_' timestamp '.csv']);
writetable(T,out_csv);

% ---------------------- Bar chart (mean normalised fractions) ----------
mean_norm = mean(norm_probs(nz,:),1);
fig = figure('Visible','off');
bar(mean_norm);
set(gca,'XTickLabel',tissue_names,'XTickLabelRotation',45);
ylabel('Mean Norm Fraction'); ylim([0 1]);
title(sprintf('Tissue Composition (MIT resample, Zoom>=%.2f, LO>=%.2f, Tissue>=%.2f)', ...
    ZOOM_THRESH, LO_THRESH, TISSUE_THRESH));
png_file = fullfile(out_dir, ...
    ['tissue_comp_norm_MIT_zoom' strrep(num2str(ZOOM_THRESH),'.','p') ...
     '_lo' strrep(num2str(LO_THRESH),'.','p') ...
     '_tissue' strrep(num2str(TISSUE_THRESH),'.','p') '_' timestamp '.png']);
saveas(fig,png_file); close(fig);

% ---------------------- Bar chart (mean raw probabilities) -------------
mean_raw = mean(raw_probs(nz,:),1);
fig2 = figure('Visible','off');
bar(mean_raw);
set(gca,'XTickLabel',tissue_names,'XTickLabelRotation',45);
ylabel('Mean Raw Probability'); ylim([0 1]);
title(sprintf('Raw Tissue Probabilities (Zoom>=%.2f, LO>=%.2f, Tissue>=%.2f)', ...
    ZOOM_THRESH, LO_THRESH, TISSUE_THRESH));
png_file2 = fullfile(out_dir, ...
    ['tissue_comp_raw_MIT_zoom' strrep(num2str(ZOOM_THRESH),'.','p') ...
     '_lo' strrep(num2str(LO_THRESH),'.','p') ...
     '_tissue' strrep(num2str(TISSUE_THRESH),'.','p') '_' timestamp '.png']);
saveas(fig2,png_file2); close(fig2);

fprintf('Raw tissue probability bar chart saved: %s\n', png_file2);

% ---------------------- Report ----------------------------------------
fprintf('\n=== OUTPUT FILES ===\n');
fprintf('CSV : %s\n', out_csv);
fprintf('Mask: %s\n', out_mask_file);
fprintf('Bar : %s\n', png_file);
fprintf('Zoom: %s\n', zoom_resamp_file);
fprintf('LO  : %s\n', LO_resamp_file);
fprintf('All saved in: %s\n', out_dir);
