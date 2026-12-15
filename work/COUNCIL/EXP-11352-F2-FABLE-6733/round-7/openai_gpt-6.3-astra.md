BLOCKING: none

NON-BLOCKING:
- Opening and versions (T1, W8) | Keep the requested reopening phrase and package version. `proof-README.md:117` confirms both. The [issue tracker’s retest](https://github.com/QubesOS/qubes-issues/issues/8993) and [package version request](https://github.com/QubesOS/qubes-issues/issues/11086) support this choice.
- Explanation and scope (W1, W4, S3, T2, T7) | Keep the distinction between atomic replacement and interface timing. It answers the [original objection](https://github.com/QubesOS/qubes-issues/issues/6733). The halted, moved and reassigned address cases correspond to F2-4, F2-2 and F2-5 respectively.
- Measurements (W8, S2, T7) | Keep “262 such packets … over 2.42 seconds.” F2-2 records exactly that count and elapsed time with a 2.5-second lookup. `proof-README.md:17` defines the interval. Line 107 confirms zero in five runs with a 0.1-second lookup. The revised wording removes the incorrect upper bound without implying a general timing guarantee.
- Evidence placement and disclosure (T3, T5, T6) | Keep one comparison visible and leave the full traces, remaining limitation and implementation details in the linked PR. This avoids the repetition criticized in [core-admin#905](https://github.com/QubesOS/qubes-core-admin/pull/905). The final disclosure follows [desktop-linux-manager#338](https://github.com/QubesOS/qubes-desktop-linux-manager/pull/338) and the supplied review record.
- Linguistic checks | No further W1–W10, S1–S11 or T1–T7 objections. The mechanical checker returned zero failures and warnings; its spaCy detectors were unavailable, so I checked the constructions manually.

CHOICE: n/a

VERDICT: ready
