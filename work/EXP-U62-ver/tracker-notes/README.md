# Tracker notes from EXP-U62-ver

Nothing here goes to a PR, an issue or a mail. No finding is a security issue, and non-security findings get tracker notes only (user decision, 14 Dec). The docs lane applies these notes; the proof folders can be published as they are.

| What | Note for the tracker | Source |
|---|---|---|
| EXP-U62-01, Qubes Update window on `main` stops on a 64 KiB qube line | Record as a tracker-only `[bug:low]` for qubes-desktop-linux-manager `main`. It isn't in any release, and 4.3.26 is fine. A fix must drop the rest of an overlong line instead of reading it as a new line. | `proof-for-publish/QubesOS__qubes-desktop-linux-manager__updater-64k-line-stall/` |
| EXP-U62-02, `qubes-vm-update --no-progress --show-output` after a failed update | Record as a tracker-only `[bug:low]` for qubes-core-admin-linux. On 4.3.26 the failure reason is lost, and on `main` both streams print twice. The pattern is visible, unreported, in the output pasted in QubesOS/qubes-issues#9449. | `proof-for-publish/QubesOS__qubes-core-admin-linux__vmupdate-no-progress-lost-stderr/` |
| EXP-U62-03, tray mixes `QubesVM` objects and names | Don't record it as a bug. qubesadmin compares a `QubesVM` equal to its name and hashes it by name, so the tray's sets behave correctly; a live check on 4.3.26 and `main` showed every add and remove pairing up. | `../logs/05-extra-checks.log` |
| Finding 06(b) in `audit/tcb/historical-qsb-gap-components.md` | Correct the updater half in place: qubes can't reach the strict `.decode()` there. | `finding06-correction.md` (why, evidence, how to apply), `finding06-replacement.md` (the new sentences) |
| EXP-U62 coverage (no security issue in update output handling) | Can be cited as a re-checked negative result. Escape bytes from a qube never reached the dom0 terminal, the pipes the window reads, or the per-qube dom0 logs, on 4.3.26 and `main`. A qube also can't make text or status appear under another qube's name. | `../SUMMARY.md`, `../results/cli_stand-in_results.json` |
