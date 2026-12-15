# Planned in-place edit (optional, small): Gizooyx/qubes-os-helper#1

Lane TR2d. No run needed (see triage.md). The body states its evidence tier plainly ("Tested with `pytest` and a fake
`qvm-run` ... not tested on a live `dom0`"). Since then the fix PR Gizooyx/qubes-os-helper#2 carries a live run on
bare-metal Qubes OS 4.3.2 (tracker 41efbb3), so two phrases are stale. This edit only updates them; it is optional.

The live run covers the FIFO, crafted hardlink, `_grains`/`_modules`/`top.sls` formula names and `remote_name='..'` cases.
It does not cover setuid bits under `use_sudo=True`, the early-pipe-break bypass, the `\056` unquote case or Salt
running `_grains` under `test=True`; those stay harness/code-reading claims, so the sentence keeps the pytest scope.

Replace:

```
Tested with `pytest` and a fake `qvm-run` (`119/119` upstream tests + `22/22` security tests pass with a +8/-4 line patch; not tested on a live `dom0`). Opening a PR with the fix.
```

with:

```
Tested with `pytest` and a fake `qvm-run` (`119/119` upstream tests + `22/22` security tests pass with a +8/-4 line patch). The fix is #2, which also shows the FIFO, hardlink, formula-name and `..` cases on a live Qubes OS 4.3.2 `dom0` before and after.
```

Proof link (already in #2's body): https://github.com/faycalbaklouti/qubes-os-security-lab/blob/41efbb3e61bc0c9a6e5d60f65746ea62d8547461/proofs/Gizooyx__qubes-os-helper__2/README.md
