# EXP-COV-PUB: coverage page for the 12 Dec uncovered-territory audits

Tracker commit 5944e5d06bfb61517aae5cc70bf0456e8adc736d (pushed via gate_push.py under .tracker.lock).

- docs/uncovered-territories-coverage-2026-12-12.md (new): area list, table 1 (20 submissions), table 2 (surfaces that held up), table 3 (held / tracker-only / retracted / withdrawn), same-day kernel and Xen note.
- docs/not-sent-accounting-2026-12-12.md: section 3-E marked sent (#11408, anaconda-addon#30); new 3-G addendum.
- README.md: top "New, 12 December" link; section 1b with #11404, #11406, #11407, #11408, qubes-builderv2#274.
- check_index.py EXPECTED extended to #11404-#11408; github-issues-2026-12-12.json refreshed from the GitHub API at 21:10:34 UTC (77 issues; titles and labels updated, no state changes).
- check_index PASS (77 linked issues, 6488 local links), test_index 10 passed, secret_scan PASS, exact-secret scan 0 hits, own lab-hostname grep on the diff clean.
- Nothing posted on GitHub or Matrix.
Note: #11406 got a maintainer reply (marmarek: QUBES_OEM intentional; OEMDRV "we can disable ... as an extra hardening"); recorded in table 1.
Note: EXP-U9 said a full KVM install with the patched 50-qubes.ks was run; the published proof (extra-rpm-keys) says it was not, so the page follows the proof.
