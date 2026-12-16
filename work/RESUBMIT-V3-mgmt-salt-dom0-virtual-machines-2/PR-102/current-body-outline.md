# Current body of PR #102 (live, 61,782 characters), outline

## Visible text (verbatim, everything above the first fold)

An interface qube keeps global write access to the Admin API after you lower its global permissions in pillar and apply the state again. Salt reports success.

Security grounds: an attacker who controls that qube can still create qubes and set global properties in dom0. This affects users who opt into `sys-gui` or one of its variants and later lower the permission, even by removing the qube as documented and setting it up again with `ro`. Shown on Qubes OS 4.3.2 with the stock package: after the change to `ro`, `sys-gui` created a qube and set a global property.

The state only appends the policy entries for the value of `admin-global-permissions`. Now it also removes the entries of the other value, `ro` or `rwx`. Both sets go when the key is missing, when its value is neither `ro` nor `rwx`, or when the pillar top is disabled. The state removes only lines in the exact form it writes, whoever added them. If you already lowered the permission, apply the state once more after updating, with its pillar enabled.

I tested the change as RPMs on Qubes OS 4.3.2, with the dom0 part of a `sys-gui` setup. With `main`, creating the qube and setting the property still worked. With this commit, dom0 refused both calls (`Request refused`), and so did the build of the commit cherry-picked onto `release4.3`. `sys-gui-gpu` and `sys-gui-vnc` were only rendered, not set up. The transcripts and the test script are in the [test record](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/001b2a063060b81f96a6f313f1fb178d2a936c50/proofs/QubesOS__qubes-mgmt-salt-dom0-virtual-machines__gui-global-permissions/README.md).

## Folds (summary lines only; each holds a long verbatim transcript excerpt)

- Before: unmodified main (4.4.0 RPM), the change from rwx to ro
- After: this commit (4.4.0 RPM), the same step
- Regression checks with this commit (4.4.0 RPM), steps 3 to 12
- release4.3: this commit cherry-picked (4.3.19 RPM), the same step

## Lines after the last fold (verbatim)

Fixes QubesOS/qubes-issues#11416

Models used: finding by Claude Opus 5.5, verification by Gemini 4 Neon and Claude Fable 5.2, patch by Claude Fable 5.2, commit message by Claude Fable 5.2 and Claude Opus 5.5, review by GPT 6.3 Astra, Gemini 4 Neon, Claude Opus 5.5 and Claude Fable 5.2, text by Claude Fable 5.2 and Claude Opus 5.5.

Written with AI assistance.
