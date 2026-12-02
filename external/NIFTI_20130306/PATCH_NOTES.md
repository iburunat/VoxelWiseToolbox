# NIFTI_20130306 — modified copy

This folder contains Jimmy Shen's *Tools for NIfTI and ANALYZE image*
(MATLAB File Exchange #8797), version NIFTI_20130306, redistributed under its
original BSD licence. **One change has been made to the original.**

## The change

The header read/write routines chose their character format from the first
character of the MATLAB version string:

```matlab
v6 = version;
if str2num(v6(1)) < 6
    directchar = '*char';
else
    directchar = 'uchar=>char';
end
```

That was correct when versions read `7.1`. From R2023b the version string
starts `23.`, `24.`, `25.`, so `str2num('2') < 6` is true and the legacy format
is selected, corrupting header text fields including `descrip` and `magic`.
Because `magic` is how the reader tells NIfTI from Analyze, the failures that
follow are subtle rather than loud.

Each occurrence now parses the full major version:

```matlab
v6 = version;
v6parts = strsplit(v6, '.');
if str2double(v6parts{1}) < 6
```

Files changed: <FILL IN>

## You do not need to do anything

The copy in this folder is already patched. `fmri_checknifti`, called by
`fmritoolbox_setup`, verifies it at startup and is silent when the copy is
intact. It warns only if this folder has been replaced by an unpatched
download.

## Re-applying the change

If you replace this folder with a fresh copy from File Exchange, re-apply the
fix once:

```matlab
patch_nifti_version_check(fullfile(toolbox_root, 'external', 'NIFTI_20130306'))
```

`tools/patch_nifti_version_check.m` edits in place, keeps a `.bak` of each file
and is safe to re-run; delete the `.bak` files once you are satisfied. Its help
describes the change in full. It is a maintenance tool and is never called at
runtime — nothing in the toolbox rewrites its own source files.

## Credit

The diagnosis and fix are due to Alan Miranda (File Exchange comment on
*Tools for NIfTI and ANALYZE image*, 2024).