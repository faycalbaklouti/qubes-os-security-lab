Title: Honor test mode in qvm.prefs and qvm.devices [bug:mid]

`qvm.prefs` and `qvm.devices` apply property changes and device assignments to live qubes even when Salt runs with `test=True`, unlike `qvm.service`, `qvm.features`, `qvm.tags`, and `qvm.firewall`. Guard the live `qubesadmin` mutations in `prefs()` and `devices()` with `if not __opts__.get('test'):` while still recording predicted changes.

Fixes QubesOS/qubes-issues#9279

### Verification
- Unit/regression tests (`finding-04/poc/test_finding_04.py` on `763d1862`).
- Pending before opening PR (Rule 6a): live Qubes OS 4.3.2 `dom0` `qubesctl qvm.prefs ... test=true` and `qvm.devices` end-to-end run (`EXP-U17-ver`) + tracker proof permalink.

Written with AI assistance.
