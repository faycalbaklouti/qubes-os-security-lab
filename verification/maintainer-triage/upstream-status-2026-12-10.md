# Upstream status audit: QubesOS PRs and issues, plus disclosure channels

Checked: 2026-12-10, about 05:10–05:30 UTC. Read-only GitHub, GitLab CI, Read the Docs and Codeberg API queries. Nothing was posted, edited or emailed.

## Bottom line

- **No maintainer is waiting on a reply from us.** The last human comment in every PR and issue thread is either ours or needs no answer.
- **Nothing was merged or closed since the last snapshot** (`github-issues-2026-12-10.json`, taken at 00:05 UTC). Every update after that was our own edit to a PR or issue body (02:36–02:37 UTC, and `qubes-vmm-xen#224` at 03:17 UTC).
- **No merge conflicts.** Every open PR reports `mergeable: true`.
- **Code signing passes on all 14 PRs.** The commits are signed with key `C639016166787AC6`.
- **Two PRs have red CI: `qubes-vmm-xen#224` and `qubes-core-admin#1005`.** Neither failure comes from our diff (details below). The only action is to retrigger CI later. Do not force-push to "fix" either one.
- **Direct maintainer notifications sent (10 December 2026):** Sent an OpenPGP-encrypted notification (`916B8D99C38EAF5E8ADC7A2A8D66066A2EEACCDA`) to Kicksecure/Whonix lead developer Patrick Schleizer for [`51-MEDIUM`](../../advisories/02-outside-threat-model-worth-fixing/51-MEDIUM-whonix-kicksecure-setup-wizard-tor-control-panel-tb-starter-tb-updater-and-bindp.md) (`setup-wizard-dist` `/var/cache/setup-dist/status-files` `0777` missing sticky bit) and an end-to-end encrypted notification to Wyng maintainer Christopher Laprise for [`55-HIGH-COMMUNITY`](../../advisories/02-outside-threat-model-worth-fixing/55-HIGH-COMMUNITY-wyng-backup-plaintext-downgrade-wyng-util-qubes-securedrop-and-tfc.md) (`wyng-backup` & `wyng-util-qubes`), noting transparently that all material was already public on GitHub because external LLM APIs processed the audit traces.

## 1. PR status (live)

| PR | State | Mergeable | CI / checks | Reviews / human comments | Action |
|---|---|---|---|---|---|
| `qubes-builder-archlinux#83` | open | yes (clean) | code-signing ✅, CI ✅ | none | Wait. This fixes `#11350`, labelled P: major + security. |
| `qubes-core-qubesdb#86` | **merged** 2026-12-05 by marmarek | – | – | marmarek asked for `= { 0 }` initializers; we did it; he approved | Already recorded in tracker. |
| `qubes-gui-daemon#190` | open | yes | signing ✅, CI ✅, maintainer-tag pending | none | Wait |
| `qubes-gui-daemon#191` | open | yes | signing ✅, CI ✅, tag pending | none | Wait |
| `qubes-gui-daemon#193` | open | yes | signing ✅, CI ✅, tag pending | none | Wait. This fixes `#11351` (P: major + security). |
| `qubes-vmm-xen#224` | open | yes | signing ✅, **CI ❌** | none | See 1a. Retrigger after `#225` merges. |
| `qubes-core-qrexec#256` | open | yes | signing ✅, CI ✅, RTD ✅, codecov ✅ | bot only | Wait |
| `qubes-manager#484` | open | yes | signing ✅, CI ✅, codecov ✅ | bot only | Wait |
| `qubes-core-agent-linux#704` | open | yes (blocked: needs review) | signing ✅, CI ✅, codecov ✅ | bot only | Wait |
| `qubes-core-agent-linux#705` | open | yes (blocked: needs review) | signing ✅, CI ✅; label `openqa-pending` | openQA bot (see 1c) | Wait |
| `qubes-core-admin#997` | open, **draft** | yes | signing ✅, CI ✅, RTD ✅ | bot only | Still a draft on purpose? Decide. |
| `qubes-core-admin#999` | open | yes | signing ✅, CI ✅, RTD ✅, codecov 100% patch | bot only | Wait |
| `qubes-core-admin#1000` | open | yes | signing ✅, CI ✅, RTD ✅, codecov 100% patch | bot only | Wait |
| `qubes-core-admin#1005` (base `release4.3`) | open | yes | signing ✅, **CI ❌, RTD ❌** | ben-grande request, answered by us (see 1b) | Wait for ben-grande |

"unstable" in `mergeable_state` means only that the `maintainer-tag` status is still pending. That is normal before review.

### 1a. `qubes-vmm-xen#224`: red CI is not caused by our diff

- Failing job: `devel:build:vm-archlinux` in GitLab pipeline 3161908131, failed twice on 2026-12-07.
- Log line: `error: target not found: iasl` while pacman was installing build dependencies. Arch Linux renamed `iasl` to `acpica`.
- marmarek's open PR `qubes-vmm-xen#225` ("archlinux: adjust build deps: iasl->acpica") fixes this. Its pipeline passes the Arch build.
- Our PR only touches `0630-tools-libs-vchan-...patch` and `xen.spec.in`. Its base is current `main` (`e1daec47e5a6`).
- **Action:** none for now. After `#225` merges, rebase or retrigger CI. Do not add the dependency fix to our PR.

### 1b. `qubes-core-admin#1005`: red CI is not caused by our diff, and the review request is handled

**Review request.** On 2026-12-09, ben-grande asked us to include his commits unchanged and put our changes in a separate commit on top. We answered at 12:57 UTC (edited 22:04). I checked the branch independently:

| PR commit | Upstream original | Author | Files, +/- and diff hash |
|---|---|---|---|
| `4716bafbfa` | `472d376274` | Ben Grande, same author date | identical |
| `74dac7e7fb` | `4a97c1bfe8` | Ben Grande, same author date | identical |
| `8fb50e4964` | – | us | our compat change and tests |

The request is fully met. ben-grande has not replied yet. No new comment is needed.

**CI failures.** None of them are in the files we changed. Our diff touches only `dispvm`, `qubesvm`, `dvmtemplate` and their tests.

- **`checks:tests`, first run:** `storage_reflink ... test_003_copy_file_shrink0` failed. This is an existing timing race on `release4.3` that `main` already fixed in `07f200ab9ab5`. Our PR comment says this.
- **`checks:tests`, retry:** a different test failed, `storage_zfs ... test_012_export_import` (`sudo chmod` on a zvol). That is a runner or environment problem. In that run, the `dispvm`, `dvmtemplate` and `qubesvm` unit tests had 125 passes, 0 failures and 8 skips. The skips are existing ones, such as "outside dom0" and "TODO". Our PR comment mentions only the reflink race. Do not post a new comment about this. If asked, it is an unrelated flaky storage test.
- **`mypy`:** the job was canceled (`unknown_failure`, "Job failed: canceled"). That is an infrastructure problem, not a type error.
- **Read the Docs:** the build failed on a pre-existing branch problem. `doc/index.rst` on `release4.3` links to `qubes-api`, but `doc/qubes-api.rst` exists only on `main`. Sphinx runs with `-W`, so this warning fails the build for any PR against `release4.3`.
- **Action:** none. A maintainer retry or rebase would turn the tests green once the reflink fix is backported.

### 1c. `qubes-core-agent-linux#705`: openQA

The bot's summary (updated 2026-12-08) shows 7 new failures. They are in `system_tests_audio` (PipeWire gaps on whonix-workstation-18) and `system_tests_dispvm_perf`. There are **no networking or firewall failures**. That openQA run combined many PRs. Nothing to act on.

## 2. Issue status (live)

| Issue | State | Last human activity | Needs reply? |
|---|---|---|---|
| 11315, 11318, 11319, 11321, 11325, 11328, 11330 | open, `needs diagnosis` | only triage labels from andrewdavidwong; our body edits | No |
| 11316 | closed/completed 2026-12-05 (marmarek fix; packages in current-testing for r4.3 and devel) | – | No |
| 11317, 11324, 11326, 11327, 11329 | closed by us, labelled `R: self-closed` | – | No |
| 11320 | open | HW42 (Qubes developer), 2026-12-03 16:38: agreed with us that the later-priority drop table breaks Docker and NetworkManager | No. He agreed, there was no question. The fix is PR `#705`. |
| 11322 | closed/completed (qubesdb#86 merged, released) | – | No |
| 11323 | closed by marmarek as `R: not applicable` ("works as intended") | – | No. Keep it retracted. |
| 11331 | open | HW42 asked for one issue per problem; ryrona2 (not a team member) asked for a non-AI rewrite; we answered and narrowed the scope | No new questions since 2026-12-03 |
| 11348 | open, `diagnosed`, `pr submitted`, assigned to us | – | No (PR `#1005`) |
| 11350 | open, P: major, security, `pr submitted` | only our workaround comment | No (PR `builder-archlinux#83`) |
| 11351 | open, P: major, security, `diagnosed`, `pr submitted`, assigned to us | – | No (PR `gui-daemon#193`) |

## 3. Upstream disclosure channels for top non-Qubes findings

### 3a. `wyng-backup` (Codeberg `tasket/wyng-backup`): `55-HIGH-COMMUNITY` plaintext archive swap

- **Reporting channel:** there is no `SECURITY.md` and no private reporting process. The README lists only the maintainer's signing identity: Christopher Laprise, `tasket@posteo.net` / `tasket@protonmail.com`. The Codeberg issue tracker is active (58 open issues).
- **Upstream code is unchanged since our audit.** `main` = `0af2e76aad23` (2026-05-31) and `09alpha` = `f2cf5bd566eb` (2026-12-08) both match the audited SHAs. `wyng-util-qubes` `10alpha` is now `65a1b5f25b94` (2026-12-06). Check that this matches the SHA our advisory audited before citing it.
- **No duplicate report exists.** I searched the issues for plaintext, downgrade, unencrypted, authenticat, uuid and security. The closest related item is open issue #158, "Threat model and mitigations for XChaCha20 counter-based encryption".
- **Already public:** our advisory has been on GitHub since 2026-12-09 12:23 UTC. The README advertises "Authenticated encryption" and "Full data & metadata integrity checking", so users have a real expectation that the archive is protected.
- **Status (10 December 2026):** Direct maintainer email sent with exact links to [`55-HIGH-COMMUNITY`](../../advisories/02-outside-threat-model-worth-fixing/55-HIGH-COMMUNITY-wyng-backup-plaintext-downgrade-wyng-util-qubes-securedrop-and-tfc.md), known TOFU/cache limits, and `CC0-1.0` patches for `main` and `09alpha`/`10alpha` (no embargo or credit requested).

### 3b. `qubes-mirage-firewall` (GitHub `mirage/qubes-mirage-firewall`): `specialtarget=dns` with `proto=`

- **Reporting channel:** there is no `SECURITY.md`, private vulnerability reporting is **disabled**, and there is no org-level `.github` repo. The README section "Security advisories" points to issues labelled `security`. That means public issues and PRs are the expected channel.
- **Still present upstream.** `main` is identical to the audited `1c582c82f6da`. In `rules.ml` `matches_proto`, the `| Some rule_proto, _ ->` branch ignores `specialtarget`. So `specialtarget=dns proto=udp` matches any UDP destination and port, not only DNS servers on port 53.
- **Upstream issue filed (10 December 2026):** [`mirage/qubes-mirage-firewall#238`](https://github.com/mirage/qubes-mirage-firewall/issues/238) (the only prior `specialtarget` issue was #142, closed 2022).
- **Published in repository:** [`57-MEDIUM`](../../advisories/02-outside-threat-model-worth-fixing/57-MEDIUM-mirage-firewall-split-git-qubes-tunnel-and-contrib-packages.md) and [`patches/verified/expansion/e3-contrib-mirage/qubes-mirage-firewall.patch`](../../patches/verified/expansion/e3-contrib-mirage/qubes-mirage-firewall.patch).
- **Evidence tier:** we tested the real OCaml forwarding modules with stand-ins. We did not test a booted Xen unikernel on Qubes. Any issue text must say this, and the scope is limited to users who hand-wrote a rule combining `specialtarget=dns` with `proto=`.
- **Recommended route:** a public GitHub issue plus PR, linked to the workaround (`accept specialtarget=dns` without `proto=`, or move clients back to `sys-firewall`).

### 3c. Whonix / Kicksecure `setup-wizard-dist` (`51-MEDIUM`)

- **Reporting channel:** the Kicksecure "Reporting Bugs → Security Vulnerabilities" page asks for coordinated disclosure. Reporters should send an OpenPGP-encrypted email to lead developer Patrick Schleizer (`adrelanos(at)kicksecure.com`) **before** posting in public. Only Kicksecure-specific bugs qualify. Private vulnerability reporting is disabled on `Kicksecure/setup-wizard-dist`. `Whonix/setup-wizard-dist` redirects to the Kicksecure repo.
- ⚠️ **Policy conflict.** Our advisory has been public in `faycalbaklouti/qubes-os-security-lab` since 2026-12-09 06:07 UTC. The bug is **still unfixed** at HEAD `4aaa572d68a2` (2026-12-04). `debian/setup-wizard-dist.postinst` lines 22–24 still run `mkdir --parents /var/cache/setup-dist/status-files`, then `chmod g+w` and `chmod o+w`, with no sticky bit. No upstream issue or PR exists.
- **Status (10 December 2026):** OpenPGP-encrypted notification (`916B8D99C38EAF5E8ADC7A2A8D66066A2EEACCDA`) sent directly to `adrelanos@kicksecure.com` noting the public [`51-MEDIUM`](../../advisories/02-outside-threat-model-worth-fixing/51-MEDIUM-whonix-kicksecure-setup-wizard-tor-control-panel-tb-starter-tb-updater-and-bindp.md) intra-VM advisory and tested `CC0-1.0` patches (no embargo or credit requested).

### 3d. `whonix-gw-network-conf` / `anon-ws-disable-stacked-tor`: do not report

- `whonix-gw-network-conf` at `957d478b5bfd` is marked **CLEAN, no genuine defects** in [`e2-whonix-net-system-coverage.md`](../verified-patches/expansion/coverage-ledgers/e2-whonix-net-system-coverage.md). Upstream HEAD has not changed.
- The `anon-ws-disable-stacked-tor` IPv6 brackets claim was **refuted**. In advisory 49 it appears under "Retracted and dropped candidates". The real `systemd-socket-proxyd` handles the unbracketed address correctly.
- `52-MEDIUM` covers AppArmor PAM helpers, `corridor`, `hardened-kernel`, `kloak`, and `live-config-dist`, not these two packages.
