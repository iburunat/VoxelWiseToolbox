demo_rsa
========

% DEMO_RSA  Representational similarity analysis of a set of condition maps.

Description
-----------

Demonstrates how fmri_rsa compares the dissimilarity structure of brain responses with the structure a model predicts. Eight condition maps are simulated in two categories of four, so the expected representational geometry is known in advance and recovery can be checked.

RSA is applied within a region. Dissimilarity computed over mostly signal-free voxels is dominated by noise, so the analysis is run inside the territory where the structure was planted, in a control region without it, and then across every atlas region in turn.

We also test a second model that is wrong. If a method recovers any model, it proves nothing, so this control is a key part of the test.

**Steps:**

1. Simulate condition maps with a known category structure
2. Build the model RDM, and a control model that should not fit
3. RSA inside the planted territory, and in a control region
4. RSA across every atlas region
5. Display the RDMs and the region-wise result

See Also
--------

:doc:`fmri_rsa <../modules/fmri_rsa>` · :doc:`fmri_corrmat <../modules/fmri_corrmat>` · :doc:`fmri_simdata <../modules/fmri_simdata>` · :doc:`fmri_regionmask <../modules/fmri_regionmask>` · :doc:`fmri_loadatlas <../modules/fmri_loadatlas>` · :doc:`fmri_reg2vox <../modules/fmri_reg2vox>` · :doc:`fmri_showslices <../modules/fmri_showslices>` · :doc:`demo_naturalistic <demo_naturalistic>`

