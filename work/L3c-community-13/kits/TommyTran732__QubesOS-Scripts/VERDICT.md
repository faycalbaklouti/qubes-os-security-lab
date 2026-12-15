# TommyTran732/QubesOS-Scripts: VERDICT

Recommendation: DO_NOT_SEND (reason: no real impact). `[low priority]`: n/a.

- Upstream https://github.com/TommyTran732/QubesOS-Scripts `master` HEAD
  `b363084b28886529c53fcc620c40d73510b9f92f` (2026-10-05), unchanged since the audit. Personal
  hardening scripts; maintained.
- Finding: the `download()` helpers use `curl -s` without `--fail`, so an HTTP error page would be
  written over the target config file. Still present at HEAD.
- Checked every URL the scripts download (`download ` calls, 39 unique URLs) from the lab host on
  2026-12-12: all return HTTP 200. So nothing breaks today; the bug only matters if a URL starts to
  404, which the author would notice when re-running their own scripts.
- The other parts of the tracker patch (`0600` under `umask 077`, proxy scheme, `dom0.sh` sed scope)
  are cosmetic.
- Tracker note: "Not sent upstream: robustness only; all download URLs currently resolve (200)."
