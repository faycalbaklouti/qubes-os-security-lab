# qubes-manager#487: rewrite held, the PR stays closed

QubesOS/qubes-manager#487 (`settings: show and clear the PCI no-strict-reset option [bug:low]`) was closed by its
maintainer on 15 Dec 2026 because its description and a code comment were unreadable. We rewrote the change from
scratch (the strict reset choice is kept per device instead of per port, the option is removed instead of stored
as `False`, and the window reads the choice back after Apply), tested it on a real Qubes OS 4.3.2 system with
eight scenarios before and after, and reviewed it internally. The last review still found one case the rewrite
gets wrong (a port-wide assignment of a port that has no device at all), and our rule is not to ask a maintainer
to reopen code that keeps failing review. So the PR stays closed, and the rewrite, its test logs and screenshots,
and the one-line fix for the open point (tested in CI, not yet reviewed) are published on the proof page:
proofs/QubesOS__qubes-manager__487-v3/README.md. The bug itself (QubesOS/qubes-issues#5554, reported by marmarek)
stays open upstream.

Written with AI assistance: Claude Fable 5.1 wrote the code, the tests, the test scripts and this note, GPT 6.3 Astra reviewed the code, the live runs and screenshots come from a script on a real Qubes OS 4.3.2 system, and nothing was checked by hand.
