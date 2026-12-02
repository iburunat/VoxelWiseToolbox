%% DEMO_RSA  Representational similarity analysis of a set of condition maps.
%
% Demonstrates how fmri_rsa compares the dissimilarity structure of brain
% responses with the structure a model predicts. Eight condition maps are
% simulated in two categories of four, so the expected representational
% geometry is known in advance and recovery can be checked.
%
% RSA is applied within a region. Dissimilarity computed over mostly
% signal-free voxels is dominated by noise, so the analysis is run inside
% the territory where the structure was planted, in a control region
% without it, and then across every atlas region in turn.
%
% We also test a second model that is wrong. If a method recovers any
% model, it proves nothing, so this control is a key part of the test.
%
% Steps:
%   1. Simulate condition maps with a known category structure
%   2. Build the model RDM, and a control model that should not fit
%   3. RSA inside the planted territory, and in a control region
%   4. RSA across every atlas region
%   5. Display the RDMs and the region-wise result
%
% See also: fmri_rsa, fmri_corrmat, fmri_simdata, fmri_regionmask,
%           fmri_loadatlas, fmri_reg2vox, fmri_showslices, demo_naturalistic

clear; close all;
if exist('fmritoolbox_setup', 'file')
    fmritoolbox_setup;
else
    error('Please run fmritoolbox_setup.m from the toolbox root first.');
end
fprintf('=== VoxelWise Toolbox representational similarity demo ===\n\n');

%% Parameters
% -------------------------------------------------------------------------
n_sources = 6;        % spatial sources used to build the condition maps
n_cond    = 12;       % conditions (stimuli); see the note below on why not 8
grp       = [1 1 1 1 1 1 2 2 2 2 2 2];      % category of each condition
bg_weight = 0.3;      % shared background present in every condition
noise_sd  = 0.5;      % measurement noise added to each condition map
nperm     = 5000;     % permutations for the RSA test
atlas_no  = 1;        % AAL
min_vox   = 50;       % smallest region worth testing
rng(7);               % reproducible

%% 1. Simulate condition maps with a known category structure
% -------------------------------------------------------------------------
% Only the spatial sources matter, so time is kept short. Category 1 loads
% on sources 1-2, category 2 on sources 3-4, and sources 5-6 show up in
% every condition as shared background. So conditions in the same category
% look alike without being identical.

[~, S_3D] = fmri_simdata(n_sources, 1, 10, 2, 0.9, [], 0.2, 2, 0);
S = fmri_vol2vect(S_3D);                      % 228453 x n_sources

W                = zeros(n_sources, n_cond);
W(1:2, grp == 1) = 1;
W(3:4, grp == 2) = 1;
W(5:6, :)        = bg_weight;                 % shared across all conditions
W = W + 0.25 * randn(size(W));                % within-category variation

cond_maps = S * W;                            % 228453 x n_cond
cond_maps = cond_maps + noise_sd * randn(size(cond_maps));

% The area where the structure was planted, plus a control region of the
% same size taken from voxels no source reaches. The sources have Gaussian
% skirts, so the control threshold is much stricter than the analysis one:
% voxels just below 0.1 still carry a trace of the planted structure.

signal_mask = any(S > 0.1,  2);
outside     = find(all(S < 1e-3, 2));
ctrl_mask   = false(size(signal_mask));
n_ctrl      = min(nnz(signal_mask), numel(outside));
ctrl_mask(outside(randperm(numel(outside), n_ctrl))) = true;

fprintf('Step 1: %d condition maps, %d per category\n', n_cond, nnz(grp == 1));
fprintf('  planted territory: %d voxels of %d (%.2f%% of the brain)\n', ...
        nnz(signal_mask), numel(signal_mask), ...
        100 * nnz(signal_mask) / numel(signal_mask));
fprintf('  control region:    %d voxels no source reaches\n\n', n_ctrl);

%% 2. Model RDMs
% -------------------------------------------------------------------------
% Create the category model RDM (0 = within-category, 1 = between-category).
% The control model uses the same values but assigns categories incorrectly.
%
% Twelve conditions provide better permutation test resolution than eight,
% allowing smaller p-values.

model_rdm   = double(grp(:) ~= grp(:)');
alt         = repmat([1 2], 1, n_cond / 2);
control_rdm = double(alt(:) ~= alt(:)');

%% 3. RSA inside the planted territory, and in a control region
% -------------------------------------------------------------------------
% Compute RDMs for each region and pass them to fmri_rsa.
% Permutation testing preserves the dependence between RDM entries,
% unlike the analytic p-value.

fprintf('Step 3: RSA with %d permutations...\n', nperm);

rdm_signal = 1 - fmri_corrmat(cond_maps(signal_mask, :));
rdm_ctrl   = 1 - fmri_corrmat(cond_maps(ctrl_mask, :));

[rho,   p,   stats] = fmri_rsa(rdm_signal, model_rdm,   'nperm', nperm);
[rho_c, p_c]        = fmri_rsa(rdm_signal, control_rdm, 'nperm', nperm);
[rho_o, p_o]        = fmri_rsa(rdm_ctrl,   model_rdm,   'nperm', nperm);

fprintf('  planted territory, category model : rho = %+.3f, p = %.4f\n', rho,   p);
fprintf('  planted territory, control model  : rho = %+.3f, p = %.4f\n', rho_c, p_c);
fprintf('  control region,    category model : rho = %+.3f, p = %.4f\n', rho_o, p_o);
fprintf('  null distribution: mean %+.3f, sd %.3f\n\n', ...
        mean(stats.null), std(stats.null));

%% 4. RSA across every atlas region
% -------------------------------------------------------------------------
% Test each atlas region to find where the category structure is strongest.
% Results are descriptive and not corrected for multiple comparisons.

[~, region_names] = fmri_loadatlas(atlas_no);
n_reg   = numel(region_names);
rho_roi = nan(n_reg, 1);

ws = warning('off', 'fmri_rsa:analyticP');
for k = 1:n_reg
    m = fmri_regionmask(k, atlas_no) & signal_mask;
    if nnz(m) < min_vox, continue; end
    rho_roi(k) = fmri_rsa(1 - fmri_corrmat(cond_maps(m, :)), model_rdm);
end
warning(ws);

ranked = rho_roi;  ranked(isnan(ranked)) = -Inf;   % untested regions sort last
[sorted, order] = sort(ranked, 'descend');
fprintf('Step 4: %d of %d regions carry enough planted signal to test.\n', ...
        nnz(~isnan(rho_roi)), n_reg);
fprintf('  Strongest:\n');
for k = 1:min(5, nnz(~isnan(rho_roi)))
    fprintf('    %+.3f  %s\n', sorted(k), region_names{order(k)});
end

% Check which atlas regions contain the planted sources. Nearby regions
% may also show strong results because the simulated sources are smooth.

fprintf('  Category structure was planted at:\n');

for k = 1:4
    [~, pk] = max(S(:, k));
    fprintf('    source %d: %s\n', k, ...
            char(string(fmri_regionnumber(fmri_ind2sub(pk), atlas_no))));
end
fprintf('\n');

%% 5. Display
% -------------------------------------------------------------------------
fprintf('Visualising...\n');

rdms      = {rdm_signal, rdm_ctrl, model_rdm, control_rdm};
rdm_names = {'Neural RDM, planted territory', 'Neural RDM, control region', ...
             'Category model', 'Control model'};

figure('Name', 'RDMs', 'Color', 'w', 'Position', [100 100 1100 280]);
for k = 1:4
    subplot(1, 4, k);
    imagesc(rdms{k}); axis square; colorbar
    title(rdm_names{k}); xlabel('Condition'); ylabel('Condition');
end

% Project the region-wise values back to voxel space. Regions that were not
% tested are set to zero, so the display threshold hides them.

rho_vox = rho_roi;  rho_vox(isnan(rho_vox)) = 0;
rho_vox = fmri_reg2vox(rho_vox, atlas_no);

figure('Name', 'Region-wise RSA');
fmri_showslices(rho_vox, 1, 2, [-1 1], [], [], 1, [], 0.2);
title('Region-wise RSA with the category model (|rho| >= 0.2)');

fprintf('\n=== Demo complete ===\n');
fprintf(['The category model should fit inside the planted territory and ' ...
         'not outside\nit; the control model should fit nowhere.\n']);
