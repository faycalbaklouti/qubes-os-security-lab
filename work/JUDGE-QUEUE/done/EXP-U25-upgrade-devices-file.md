# EXP-U25-upgrade-devices-file: done (judge JQ-EXP-U25-ver, 2026-12-14T03:59:23Z)

Posted https://github.com/QubesOS/qubes-dist-upgrade/pull/26 at 2026-12-14 03:55 UTC.

- Title: `Build the LVM devices file only from devices R4.2 used [sec:mid]`
- Head: `faycalbaklouti:lvm-devices-file-r42-filter` (fork created for this PR), base `main` 2e5077735aab.
- Signed SHA: 8c446065222c5631cac7433d827f72353af6be1b, signed with C639016166787AC6 (`git am -S` of the verifier's tested patch). Author and committer faycalbaklouti <133955468+faycalbaklouti@users.noreply.github.com>, author date kept (13 Dec 16:15:44 UTC). GitHub: `verified: true` (valid). Status `policy/qubesos/code-signing`: success; `maintainer-tag` and `continuous-integration/pullrequest` pending (normal).
- Tree check: the script in the signed commit has sha256 1d72dc00b3c871e6dd834590437d8e13c2c677783f16e2cfc122fc9a496ec8a6, the "main plus patch" hash the tested package was checked against (EXP-U25-ver logs/14-patch-checks.txt). File mode stays 100755, `bash -n` passes, 23 insertions and 5 deletions in one file.
- Re-read through the API after posting: title as above, body identical to the final text (41,940 characters, 4 of 4 folds balanced, 1 table with 4 rows), last line `Written with AI assistance.`; the rendered body has the QSB-078 link, the #9421 link and the proof link.

## Priority call: sec:mid
Kind `sec`: QSB-078 (2022) names exactly this misconfiguration (dom0's LVM reading devices that qubes control) in exactly these two setups (ephemeral volatile volumes; an LVM pool next to a non-LVM pool) as a security issue, with "may prevent many management actions on qubes" and the exposure of dom0's LVM parser to untrusted data as its impact. marmarek's own completion note on qubes-issues#9421 says the devices-file migration "is mostly to ensure the feature is properly configured on in-place upgrade". The finding is a regression of that fix on the upgrade path, shown live: after the official upgrade, sys-net's volume stays in `system.devices` and sys-net makes `qvm-create` and `qvm-start` fail on the default pool. EXP-RULES' "DoS-only is not security" line was weighed; the project's own QSB for this class decides here. The text states only what was shown and says no data access was shown.
Priority `mid`: not `high`, because the setups are opt-in and the attacker must already control a qube that runs during the upgrade. Not `low`, because the entry is permanent, it hits the default pool, and it undoes a QSB fix.

## Gates
1. No user report: this is a security finding, exempt from the existing-reports-first steer (marmarek, qubes-devel msg06016: "does not apply to security issues") and from pacing (13 Dec rule). No issue or PR covers it: duplicate searches at 03:47 UTC found nothing; the repo had 0 open PRs and `main` was still 2e5077735aab right before posting.
2. Maintainer-view review of the whole script: it runs under `set -e` with an ERR trap. The stage 3 call sits after a successful distro-sync and is guarded with `|| echo WARNING`, so it can't abort the upgrade; stage 5 fails exactly as before. Naming, indentation and function style match the file. No existing helper covers this. Alternatives: importing only `qubes_dom0` would drop a user's other volume groups (I added that one sentence to the body). `release4.2`, `release4.3` and `master` all point at the same commit as `main`, so one PR on `main` covers them and no backport PR or comment is needed. We have no other PR in this repository.
3. End to end: two real in-place upgrades (stages 2 to 6) of one R4.2.4 image, official and patched, then the official `--finalize` again (fails again) and the patched one again (passes), plus a must-keep-working run. The body carries the four runs in folds and the proof permalink (checked: HTTP 200, identical to the lane copy, newest version of that folder).
4. Matrix inbox checked at 03:39, 03:55 and right before each post: the only invisiblethingslab.com messages are ben's two from 12 Dec (before 13 Dec 00:25 UTC); none after the cutoff.

## Changes against the planned text
- Title and commit subject: dropped the `r4.3:` prefix (this repository's subjects carry none).
- First paragraph: QSB-078 is now a link to the bulletin.
- Third paragraph: added "Importing only `qubes_dom0` would leave out a user's other volume groups, such as a second pool from the secondary-storage guide." (pre-empts the obvious alternative; reasoning, not a test result, and worded as such).
- Everything else, including all caveats and the not-tested list, is unchanged.
- No `Fixes` line: there is no qubes-issues ticket for this finding. Following ben's steer, the PR carries the explanation; it references qubes-issues#9421 in the text. Opening an extra issue was outside this item.

## Not claimed
The two-family cross-check of the verifier's verdict is still incomplete (EXP-U25-ver/MODELS.md: Gemini ran evidence turns, the verdict was written by Fable alone). This judge runs on Opus 5.5, the same family, and checked the claims against the logs; nothing posted claims a second-family review. If the orchestrator runs one and it refutes anything, edit or close #26.
