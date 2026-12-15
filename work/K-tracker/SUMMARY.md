# Lane K: tracker calibration (12 December 2026)

Branch `completion/calibration-20261212` in the worktree `/srv/qubes-lab/runs/completion-20261212/K-tracker/wt`, based on `origin/main` `87da5b0`. Head `b353a1852363f96f98ce4c42290110b843d788f0`. Nothing was pushed and the shared checkout was not touched. Upstream facts were checked read-only on 12 December 2026 against the GitHub API, `qubes-secpack` and xenbits.

## Commits

| Commit | What it does |
|---|---|
| `50dcbfb` | Moves the 7 retracted pages (`00b`, `00c`, `00e`, `00f`, `03`, `06` from folder 01, `19` from folder 02) to `advisories/retracted/RETRACTED-<old name>.md`. Their text is unchanged apart from a dated move note. Adds `advisories/retracted/README.md`, updates internal links and the paths in `check_index.py`. Folder 01 now lists only the 9 active pages. |
| `3d5c564` | Severity renames: `21-MEDIUM` to `21-LOW`, `27-HIGH-LOCAL` to `27-LOW-LOCAL`, `28-HIGH-LOCAL` to `28-LOW-LOCAL`, `29-HIGH-OPTIN` to `29-LOW-OPTIN` (with the marmarek, HW42 and omeg quotes). Drops "XSA candidate" from `26-HIGH-UPSTREAM`. Labels and links are updated. |
| `84a1ed3` | QSB-129: README box, rank 3 and rank 10 rows, folder-01 README, `01-HIGH` and `00d` notes, WORKAROUNDS (row 29/30, sections 0A and 1: fixed versions `7.3.7-2`, `6.18.66-2`, `6.12.120-2`; `rpm -q kernel kernel-latest`; restart dom0). Says the bulletin covers Xen's advisories (XSA-546 credits Jiwoo Kim, XSA-544 lists no credit). `00d` severity row now quotes QSB-129 instead of our CRITICAL/HIGH words. |
| `8e42529` | `#11367` / H02-02 relabelled "not a bug: intended behaviour" in all 11 places, with marmarek's quote and the `@tag:guivm-<name>` policy advice; the `#260` diff is marked do-not-apply. Advisory 20 stays MEDIUM-OPTIN (H02-01/03/04 remain, harness tier). Status: `core-admin#1009` merged (`2ae2cf76b2`, merge `df83832218`), `#11357` closed, `fwupd/fwupd#11575` merged (`0d723778367b`), `#11361` and `pvdrivers#9` closed with marmarek's reason, `#11328` and `#11360` closed. `upstream-status-2026-12-10.md` is marked as a dated snapshot. README counts replaced with dated counts (97 QubesOS PRs: 80 open, 7 merged, 10 closed; 59 qubes-issues issues, 44 open; these include the perf session's PRs). |
| `b5c11ae` | `60-MEDIUM`: quotes both closures (`vmm-xen#229`, `#230`), links the six xen-devel RFCs, states the XSA-514 `pad` part has no Qubes impact, warns that `--log=hv` drops guest console logs. `00a`, README rank 1, folder-01 README, WORKAROUNDS, triage README: `#227` declined, duplicate `#228` opened 11 Dec and closed by us 12 Dec with an apology, fix posted publicly to xen-devel 11 Dec (one day after the private report, against the tracker's own Xen submission notes). |
| `33ac24a` | Advisory 41: the YubiKey login password is still needed when `login-pass` is set; only dom0 root writes the key file. Advisory 42: `qubes-remote-support` is not shipped for R4.2/R4.3 (`QubesOS/qubes-issues#8140`), the helper already has a dom0 shell, the gap only lets a compromised `sys-whonix` guess the dom0 password during a session. Verified against L1a `kits/i-1/VERDICT.md` and `kits/i-7/VERDICT.md`. |
| `5e4b318` | Adds a one-line "Upstream (checked 12 December 2026)" note to 32 pages that did not link their own issues, PRs or RFC mails (states from the GitHub API, lore links). |
| `63621a9` | Manifest: mail table heading fixed (it said 13 threads/22 emails for a 14/23 table) and four rows added (GRUB Multiboot RFC, usbip v2, our netdev-bot reply, libxenvchan RFC), now 17 threads/31 emails. New section "Not sent upstream, and why" with 136 rows covering all 106 ledger targets. |

| `aa2fd0b` | Applies two folder-01 renames: `00a-CRITICAL` to `00a-HIGH` and `00d-CRITICAL` to `06-MEDIUM`. Severity rows, short labels (`00a-CRITICAL`, `00d-CRITICAL`, backticked `00d` in the main indexes), internal links and the checker path are updated. Folder 01 now sorts `00a-HIGH`, `01`..`05-HIGH`, `05-MEDIUM`, `06-MEDIUM`, `07`, `08`. |
| `b353a18` | Manifest: `mirage/shared-memory-ring` was sent (issue `#45`, PR `#46`), not "no reason". |

Earlier totals: 79 files changed (436 insertions, 162 deletions) up to `63621a9`. Full list: `git -C /srv/qubes-lab/runs/completion-20261212/K-tracker/wt diff --name-status -M origin/main..HEAD`.

## Gates (run before each commit, last run on `b353a18`)

- `python3 -B verification/maintainer-triage/check_index.py`: PASS (60 linked issues, 5863 local links).
- `pytest -q -p no:cacheprovider verification/maintainer-triage/test_index.py`: 10 passed.
- `python3 -B verification/maintainer-triage/secret_scan.py` on the staged and outgoing files: PASS. One pre-commit run for `aa2fd0b` crashed with `FileNotFoundError` on a staged rename (the scanner reads the old path); I re-ran it right after the commit and it passed on all 84 outgoing paths, including that commit.

The index checker only accepts `QubesOS/qubes-issues` URLs from its fixed list, so issues outside it (`#8140`, `#11352`, `#10525`) are written as plain text, not links.

## Links to the old paths outside the repository

Checked 12 December 2026 for every moved or renamed page: the 7 retracted pages, `21`, `27`, `28`, `29`, `00a` and `00d`. The REST search `author:faycalbaklouti qubes-os-security-lab` (issues and PRs, plus the same with `commenter:`) matched only 13 items, so I widened it to every issue and PR by `faycalbaklouti` and every `QubesOS` item we commented on (227 items, unrelated non-Qubes repositories excluded). For each item I read the body (if ours) and all of our own comments, review comments and reviews, and looked for any of the 13 old file names, with or without a URL.

| Item | Where | Old URL | New URL | Quoted by others | Action |
|---|---|---|---|---|---|
| `QubesOS/qubes-issues#11323` (closed) | body | `https://github.com/faycalbaklouti/qubes-os-security-lab/blob/main/advisories/02-outside-threat-model-worth-fixing/19-HIGH-OPTIN-sys-gui-device-backend-domain-check.md` | `https://github.com/faycalbaklouti/qubes-os-security-lab/blob/main/advisories/retracted/RETRACTED-19-HIGH-OPTIN-sys-gui-device-backend-domain-check.md` | none found | can be edited (not edited) |

No other body or own comment links or names any moved page. A quote check compared each hit line, in 60-character windows, and the old file name with every other user's comment, review comment and review on the item. Data: `external-old-links.json`.

Inside the repository, old paths remain only in historical, non-linked records that I left as they were: proof harness code and JSON verdicts under `reproducers/pc-control-proofs/` and `verification/pc-control-proofs/verdicts/`, `verification/full-tcb-proof-2026-12-10/*.{py,json}`, and review texts that describe the old state (`fable-5-2-p3-qemu-902-review.md`, `gemini-4-carbon-chains-review.md`, older adversarial-review files).

## Folder-01 renames (00a and 00d applied in `aa2fd0b`; the rest were proposals)

| Page | Proposal | Reason |
|---|---|---|
| `00a-CRITICAL` | `00a-HIGH` | The cross-domain page alias is live, but the dom0 step was lab-assisted and the stubdomain compromise it starts from was never shown (the `00b` first stage is retracted). No Xen advisory exists yet. |
| `00d-CRITICAL` | `06-MEDIUM` (number 06 is free now; keeps the list ordered) | We showed a NetVM crash only; QSB-129 says "the most probable outcome is a crash". It is fixed for users by QSB-129. |
| `01-HIGH` | keep | Live freed-pointer use in dom0; QSB-129 says "any qube could attempt to attack dom0". |
| `02-HIGH` | keep | Live, and Qubes issued QSB-128 for it. |
| `04-HIGH` | keep | Live leak of blocked traffic on a default install. |
| `05-HIGH` | keep | Bare-metal live capture of room audio after detach. |
| `05-MEDIUM` | keep (optionally renumber to remove the duplicate `05`) | Live; sorts after `05-HIGH`. |
| `07-MEDIUM` | keep | Live. |
| `08-MEDIUM` | keep | Live but lab-assisted; no bulletin. Wording already says so. |

Outside folder 01: `26-HIGH-UPSTREAM` rests on a userspace ASan harness only; `26-MEDIUM-UPSTREAM` would match the evidence better. Not applied: another lane is re-verifying the xenstored item.

## "Not sent upstream" table: items that still need a decision

The table marks lane B items i-1 to i-15 and v-1 to v-6 as "pending decision (completion pass 12 Dec)", except `qubes-remote-support` (i-7), now "not sent: package not shipped for R4.2/R4.3 (#8140)". These rows say "No reason recorded yet" because none of the accepted reasons fits:

- Devuan 6 template patches `05`/`06` (`waterfish/allinone`; a stopped `qubes-firewall` fails open, Trace 64).
- `qubes-app-linux-split-ssh`, `qubes-app-u2f`, `qubes-app-linux-pdf-converter`, `qubes-app-linux-input-proxy` (user-visible effects in advisories 32, 33, 41).
- Third-party community repos from advisories 54 to 57 that are not in i-10/i-11 (`Contents`, `QubesOS-Scripts`, `qcrypt`, `qubes-keepass`, `qubes-network-server`, `qubes-screenshooter`, `qubes-url-redirector`, `qubes-wireguard`, `qubes_ansible`, `securedrop-client`, `tfc`, `securedrop-workstation-keyring`, `git-remote-qubes`).

17 ledger "?" files turned out to be contacted already (rust-vmm, gentoo, wayland, Mirage, quBSD, arkenoi, Gizooyx, Whonix-Installer, `qubes-core-wg#1`, xencrsh RFC, `fwupd#11575`); the table says so.

## Not done in this lane

- gaps iii-11 (sashiko-bot findings on the usbip RFC) was not in my work list.
- The Whonix/Kicksecure rows rely on the submission ledger's record of an OpenPGP mail to the lead developer on 10 Dec 2026; I did not see that mail myself.
- Prose was written directly on Opus 5.5; no separate prose subagent.

## Files in this directory

`SUMMARY.md` (this file), `summary.json`, `external-old-links.json`, `rename.py`, `map-retracted.json`, `map-severity.json`, `msg*.txt` (commit messages), `wt/` (the worktree with the branch).
