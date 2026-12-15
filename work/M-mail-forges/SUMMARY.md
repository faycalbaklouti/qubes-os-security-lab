# Lane M: mail kits for projects on forges without an account (2026-12-12)

The orchestrator sent both kits at about 08:00 UTC. The follow-up mails in `followups/` are drafts and have not been sent.

## Status after sending (12 Dec, afternoon)

Both kits were sent at about 08:00 UTC, before the end-to-end rule existed (Devuan `<179706232691.2821643.16917241167608985966@proton.me>`, Alpine `<179706235706.2821853.11098308739323581918@proton.me>`). They were then tested end to end after the fact: built the way each project ships, installed on the bare-metal Qubes OS 4.3.2 host, before/after. Proof: `proof/devuan-allinone/README.md`, `proof/alpine-qports/README.md`. Follow-up mails (not sent): `followups/devuan-allinone.txt`, `followups/alpine-qports.txt`.

| Sent item | End-to-end verdict |
|---|---|
| Devuan 2/2 (devuan-qports firewall/OpenRC) | Works, but the mail compared different stop methods. Clean stop: 5/5 leak with and without the patch. SIGKILL: 0/5 with and without. The patch fixes "qubes-network starts while qubes-firewall is down": 5/5 -> 0/5. Correction in the follow-up. |
| Devuan 1/2 (builder) | Passwords locked, `/rw` nodev, `-updates` added: confirmed. Bug: `https://deb.devuan.org` doesn't work over HTTPS (bootstrap fell back to another mirror; the linked in-place script `07` breaks `apt-get update`, exit 100). v2 patch and `07` v2 tested end to end (exit 0). |
| Alpine 1/4 (git-remote-qubes) | Confirmed live: before, the allowed `ruddo.Git+repoA` call served repoB (`secret-in-repoB`); after, repoA only. Normal clone works only after the fix. |
| Alpine 2/4 (qubes-vm-core firewall) | Doesn't work: fails `abuild verify` on Alpine 3.25 (checksum order), `qubes-iptables` still fails (`/sbin/nft` check), `qubes-core-netvm` points at a missing script. Withdrawn in the follow-up. |
| Alpine 3/4 (input proxy) | Fix confirmed (device argument, keyboard+mouse), but the stated reason (BusyBox `sed`) is refuted: the template has GNU sed. v2 with a corrected message. |
| Alpine 4/4 (CI mirror) | Not run. |
| qubes-builder-alpine | Confirmed: HTTPS bootstrap with vendored keys, no `--allow-untrusted`, template boots, `nosuid,nodev` on `/rw`, `/home`, `/usr/local`, `/dev/shm`. |

Before sending the follow-ups:
- Publish `proof/` in the tracker and put the URL in place of `<PROOF_URL>`. The proof is plain text only, so no Git LFS is needed.
- Have a separate reviewer check the follow-up prose (clarity rule 6b). This lane has no tool to spawn a subagent.
- `hsend.py` doesn't set `In-Reply-To` on the first message. Either add an option, or send the follow-up from a mail client using the headers at the top of each file. The v2 patches (`proof/devuan-allinone/patches/v2-0001-*.patch`, `proof/alpine-qports/patches/v2-0001-*.patch`) go as replies to the follow-up.
- Tracker corrections: `tracker-proposals/NOTES.md`.

Lab incident: other tests restarted `qubesd` on the bare-metal host several times. Once (10:27 UTC) this left the LVM thin pool `qubes_dom0-vm--pool-tpool` and `vm-e2e-l7-winbuild-root` suspended, which hung every LVM operation. This lane resumed both with `dmsetup resume`. Log: `/root/e2e/M/INCIDENT-thinpool-suspended.txt` on the host, copied to `proof/alpine-qports/raw/`.

## 1. Devuan 6 Qubes template (waterfish)

- Contact: `26QijF1KPr@proton.me`, from the UID of the release-signing key `pub.asc` in `codeberg.org/waterfish/allinone` (see `contacts.md`).
- Freshness: latest release is still `R4.3-0.0.7` (`allinone.tar.xz` re-downloaded today, sha256 `c9ca23c3...bfc0`, same as audited). `waterfish/allinone` head `b13a6bcd` (2026-06-28), `waterfish/builder-devuan` `c146f82c`, `waterfish/devuan-qports` `b289ba15`: no newer source. The code only ships inside the release tarball, so the patches are `git format-patch` against a git import of its `builder-devuan` and `devuan-qports` directories.
- Patches: tracker `05` and `06` apply cleanly (`git apply --check`) to `R4.3-0.0.7`. Kit content equals the tracker diffs. `sh -n`/`bash -n` pass on all 26 changed shell/OpenRC files; `07` passes `sh -n`. Not re-run: the Devuan package rebuild and bare-metal test (Traces 62/64 stay the evidence).
- The fork `codeberg.org/Lk5tdFo3sg9PmT7/devuan-qports` (`60debefa`) has no contact; `06` doesn't apply to it as-is. Blocked on a Codeberg account.
- Recommendation: sent; send the follow-up after review (see the table above).

## 2. Alpine qports and qubes-builder-alpine (ayakael)

- Canonical repos: `https://ayakael.net/forge/qports` (default `main`, tracks R4.4; R4.3 users use branch `r4.3`) and `https://ayakael.net/forge/qubes-builder-alpine` (default `r4.3`). Codeberg mirror of the builder accepts issues (account needed). No GitHub/GitLab mirror that takes issues (the GitLab repo in the README is stale since 2024).
- Contact: `dev@ayakael.net`, the author address on the maintainer's own commits.
- Freshness: `qports` `main` `b4549947` and `qubes-builder-alpine` `r4.3` `e96243bf` are the exact audited commits; `qports` `r4.3` is `8503a4a8`.
- Patches: `38`, `40`, `41` apply to `main` and `r4.3`; `42` applies to `qubes-builder-alpine` `r4.3`; `39` applies to `main`, and cherry-picks onto `r4.3` with git's 3-way merge (only the checksum block differs).
- Tracker defect found: published `39-alpine-qports-qubes-vm-core-openrc-firewall-proxy-v2.diff` adds `dnat-to-ns-use-openrc.patch` to `source=` and `sha512sums=` but omits the file itself, so `abuild fetch` fails after applying it. The file exists in the previous wave's work tree (sha512 matches the checksum line). The kit includes it. Proposed tracker replacement: `tracker-proposals/39-alpine-qports-qubes-vm-core-openrc-firewall-proxy-v3.diff` (sha256 `ab71f3b5cc52...631f`).
- Tests re-run today (harness tier): in `alpine:3.21`, `abuild fetch`, `verify` and `prepare` pass for `git-remote-qubes`, `qubes-vm-core`, `qubes-input-proxy` on both patched `main` and patched `r4.3`. The previous wave's `test_alp01`..`test_alp04` (copied to `tests/test_alpine_kit.py`, tree path from `KIT_TREE`) fail 4/4 on the unpatched current heads and pass 4/4 on patched `main` and patched `r4.3`.
- Recommendation: sent; send the follow-up after review (see the table above).

## Files

- `kits/devuan-allinone/mail.txt`, `kits/devuan-allinone/patches/000{1,2}-*.patch`, `kits/devuan-allinone/send.sh`
- `kits/alpine-qports/mail.txt`, `kits/alpine-qports/patches/qports-main/000{1..4}-*.patch`, `kits/alpine-qports/patches/qubes-builder-alpine-r4.3/0001-*.patch`, `kits/alpine-qports/send.sh`; spare r4.3 series in `kits/alpine-qports/patches/qports-r4.3/` (not in the send list)
- `contacts.md`, `summary.json`, `tracker-proposals/`, `tests/test_alpine_kit.py`
- Source checkouts: `src/`, patched trees: `work/`

Each `send.sh` prints the `hsend.py` command (dry run first). `hsend.py` sends `mail.txt` first and the patches as replies in the same thread. It runs on the local machine, so copy the kit dir there before sending.
