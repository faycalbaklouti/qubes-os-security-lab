# J1 judge: which of the 12 prepared submissions should go out (12 Dec 2026)

Nothing was posted. Nine kits are worth sending once they are proven end to end, and three should not be sent. None of the nine can go out today: every kit rests on harness or container runs, and the user rule added on 12 Dec requires an end-to-end test in the real environment with published proof first. Each approved kit has an `e2e_plan` in `verdicts.json`.

Only one new QubesOS pull request is proposed (the 4-line yubikey fix). The account already has 81 open QubesOS PRs.

## Verdicts

| Kit | Verdict | `[low priority]` | Form | Main required change (besides the end-to-end run) |
|---|---|---|---|---|
| i-1 qubes-app-yubikey | SEND_CHANGED | yes | PR only, no qubes-issues ticket | Reproducer in the PR must be one that was run |
| i-4 split-gpg `--trusted-key` | SEND_CHANGED | yes | Issue first, patch linked, PR only on request | Fix the wrong "until `gpg --update-trustdb`" claim |
| Rudd-O/qubes-vpn IPv6 | DO_NOT_SEND | n/a | | |
| tasket boot window | DO_NOT_SEND | n/a | | |
| CertainLach GetDate | DO_NOT_SEND (confirmed) | n/a | | |
| Rudd-O shared-folders | SEND_CHANGED | no | One PR with the reproducer, no issue | Merge issue text into the PR |
| unman/shaker sys-git | SEND_CHANGED | no | One PR with the reproducer, no issue | Merge issue text into the PR |
| unman/shaker gh key | SEND_CHANGED | no | PR | Drop the tag, add sha256 and fingerprints |
| Rudd-O/qubes-pass | SEND | yes | PR | None |
| v4l2loopback | SEND_CHANGED | no | Public PR | One sentence on SECURITY.md, streaming regression, log links |
| nil0x42 screenshooter | SEND_CHANGED | yes | PR | Fix the sentence about issue #3 |
| codewhitesec keepass | SEND_CHANGED | no | PR | "Refs #10" unless the whole flow is shown on Xfce |

## What I checked myself

- All 11 target repositories are still at the commit the kits used (`git ls-remote`, 12 Dec). No duplicates found through the GitHub API.
- yubikey: re-ran the lane's PAM test in its Fedora 41 image. Upstream grants 5 logins it should deny, the patch gives 15 of 15.
- split-gpg: wrote my own probe with real GnuPG 2.4.5 and 2.4.7. The planted trust is real and lasts. See the next section for what the kit gets wrong.
- shaker gh key: `dnf install gh` in a Fedora 44 container fails with "Signature verification failed" using the repo's files and completes with the kit's files. GitHub's keyring matches the kit's sha256.
- shared-folders, sys-git, qubes-pass, v4l2loopback, screenshooter, keepass: read the upstream code at the recorded commit and compared it with the lane logs. All six bugs are in the code as described.
- No live Qubes check: the lab dom0 call did not answer within 120 s at about 08:30 UTC.

## Inaccurate claims caught

1. split-gpg, in the issue, PR and commit message: the planted trust is said to stay "until the trustdb is rebuilt (`gpg --update-trustdb`)". On both GnuPG versions `--update-trustdb` exits 0 and the key is still `TRUST_ULTIMATE`. A later import and `--check-trustdb` do not clear it either. Resetting that key's ownertrust (`echo FPR:2: | gpg --import-ownertrust`) does.
2. The same error is already public in the tracker. `advisories/WORKAROUNDS.md` tells users to clean up with `gpg --batch --update-trustdb`, and its "Am I affected?" check looks for validity `u` with ownertrust not `u`. After poisoning, GnuPG reports ownertrust `u` too, so the check prints nothing. Both need re-testing and a correction. Logs: `logs/i-4-probe3-l1a-f41.log`, `logs/i-4-probe3-l1a-trixie.log`.
3. screenshooter PR: "their `rpm -q` list shows ImageMagick but not `xwininfo`". The reporter of issue #3 never queried `xwininfo`, so this proves nothing about it.
4. keepass PR: "Fixes #10" would close a user's issue, but nobody ran the whole tool on Xfce.
5. tasket comment: states a leak on Qubes 4.2/4.3 although no one checked that a current template lacks the `iptables` binary.

## Why three kits are not sent

| Project | Reason for the public "not sent" table |
|---|---|
| Rudd-O/qubes-vpn | No commit since Nov 2017 and issues go unanswered, so a report reaches no maintainer. IPv6 is off by default. Finding, patch and workaround stay in the tracker. |
| tasket/Qubes-vpn-support | Symptom of the known 4.2 breakage (#72), already fixed by the open community PR #71. Maintainer silent since 2023. Precondition not verified on a real template. |
| CertainLach/nixos-qubes | The project requires a commit trailer naming the AI model, which our rules forbid. Small functional bug on an experimental NixOS dom0, with no way to run it end to end. |

## Decisions the orchestrator asked for

- CertainLach: I confirm DO_NOT_SEND.
- v4l2loopback: I object to switching to a confidential report. The bug has been public in our repo since 4 December, so a confidential issue would hide nothing. The maintainer fixed the comparable issue #678 in public on 1 Dec. The PR should say in one sentence why it does not follow SECURITY.md.
- Forms: where the fix is tiny and has no trade-off for the maintainer to weigh, one PR that carries the reproducer costs less than an issue plus a PR. For split-gpg the fix changes behaviour for sops users and adds a 248-line test file, so the maintainers should see the issue first.

## Not done

- No end-to-end runs. All nine plans are open, and several need the orchestrator's approval for dom0 package installs on `perf2bm`.
- I did not rewrite any public text. The changes listed per kit still need the prose step.
- No second-model review of these verdicts.

## Files

- `verdicts.json`: per kit verdict, tag, checks, required changes, `e2e_plan`, text check, and the tracker corrections.
- `logs/`: yubikey re-run, split-gpg probe outputs, dnf check. `i-4/probe*.sh` and `gh-key/t.sh`: the scripts.
- Note: my first probe had a shell function named `tr`, which recursed and filled two containers with processes for a few minutes. I removed both containers and nothing outside this lane's directory was touched.
