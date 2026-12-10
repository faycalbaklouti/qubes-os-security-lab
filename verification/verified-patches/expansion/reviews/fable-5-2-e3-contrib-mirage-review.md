# Round-5 sign-off review of lane E3: 10 patches (Mirage firewall and contrib packages)

- **Reviewer:** anthropic/claude-fable-5-2 (independent, deliberately skeptical)
- **Reviewed (read-only):** `/srv/qubes-lab/runs/expansion-20261209/lane-e3-round5/` as it stood on 2026-12-10 05:17 UTC (`patches/`, `SUMMARY.md`, `WITHDRAWN_E3.md`, `tests/`, `logs/`, `SHA256SUMS.txt`)
- **Compared with:** the Round-2 state in `verify-fable-e3-r2/snapshot/` and the fix-up `verify-fable-e3-r2/fixups/qubes-tunnel.review-fixup.diff`
- **This review lives in:** `/srv/qubes-lab/runs/expansion-20261209/verify-fable-e3-r5/`
- **Date:** 2026-12-10

## Short version

All 10 patch files pass. The two changes I asked for in Round 2 are in, and nothing else in the patches moved.

- **`qubes-tunnel.patch`:** one commit. Its tree is identical to the tree I tested in Round 2, and the only difference to the Round-2 patch is my fix-up, hunk for hunk. The commit message and `SUMMARY.md` row 3 both say the filter is best-effort. The pre-fix and post-fix logs now run all three parts.
- **`qubes-remote-desktop.patch`:** the same 3-file diff, byte for byte. The commit message no longer mentions dom0 and now says "Fedora qubes", as `SUMMARY.md` and `WITHDRAWN_E3.md` do.
- **The other eight patches** are byte-identical to the files I passed in Round 2.
- **Checksums:** 10 of 10 and 105 of 105 with `sha256sum -c --strict`.
- **Logs:** all 20 have the same header and an exit-status line. Ten fail before the patch, ten pass after it. Each post-fix log names the tree I get myself from today's patch. My own re-run of all ten tests gives the same results.
- **`.scratch-oldlogs/` is gone.** No secret, no AWS address and no instance id is in the lane files.

Three things are still open. None of them changes a patch verdict; the first one must be edited before `SUMMARY.md` is published.

- **`SUMMARY.md` row 3 overstates two details.** It says the unpatched filter missed "backslash-escaped names" and "NUL-split lines". The lane's own pre-fix log shows both blocked on the unpatched tree. Please remove the two phrases before the text is published.
- **"Built twice"** for the Mirage unikernel still has no build log in the lane. The statement is true (my two Round-2 builds of the identical patch).
- **The i3-gaps test** no longer fails in `configure`. In 3 of 30 unpatched runs i3 itself did not start, so those runs showed nothing. The lane's own logs are good runs.

I also correct three statements of my own Round-2 review in section 5. Nothing here was run on a live Qubes system. Nothing was committed, pushed or published by this review.

## 1. Verdicts

The verdict is on the patch file: its diff and its commit message.

| # | Patch | Verdict | Basis |
|---:|---|---|---|
| 1 | `qubes-mirage-firewall.patch` | **PASS** | Byte-identical to Round 2. Pre-fix log now shows the bugs on the unpatched code (12 failed checks), post-fix 21 passed. |
| 2 | `qubes-app-split-git.patch` | **PASS** | Byte-identical to Round 2. Pre-fix log now runs all four steps (24 failed checks), post-fix 39 passed. |
| 3 | `qubes-tunnel.patch` | **PASS** | Round-2 patch plus my fix-up, nothing else. Best-effort wording in the commit message. All three test parts run before and after. |
| 4 | `qubes-core-admin-addon-bridge-device.patch` | **PASS** | Byte-identical to Round 2. The 4.3 part of the lane test now runs on a clean export of tag `v4.3.53`. |
| 5 | `qubes-desktop-linux-i3-gaps.patch` | **PASS** | Byte-identical to Round 2. `configure` in the lane test now runs under `setarch -R`. |
| 6 | `qubes-remote-desktop.patch` | **PASS** | Same diff as Round 2. Commit message corrected. |
| 7 | `qubes-qmenu.patch` | **PASS** | Byte-identical to Round 2. Log rows marked `pre` now run the clean upstream base. |
| 8 | `qubes-qvm-screenshot-tool.patch` | **PASS** | Byte-identical to Round 2. |
| 9 | `qubes-app-split-browser.patch` | **PASS** | Byte-identical to Round 2. |
| 10 | `securedrop-workstation-keyring.patch` | **PASS** | Byte-identical to Round 2. |

**Required before publication:** one sentence of `SUMMARY.md` row 3 needs the edit described in section 4, item 1. It is a text change only; no patch, test or log has to change. `WITHDRAWN_E3.md` is unchanged from Round 2 and still correct.

Folder placement and severity are unchanged from Round 2 and still right: all ten in `advisories/02-outside-threat-model-worth-fixing/`, three MEDIUM and seven LOW, nothing for the QSB folder.

## 2. The requested checks

Nothing here ran on a live Qubes system or in dom0. All runs are containers on the lab host, as in Round 2.

### 2.1 `qubes-tunnel.patch`

| Check | Result | Log |
|---|---|---|
| Patch holds one commit | yes | `logs/03-tunnel-fixup-integration.log` |
| Tree after `git am` on a fresh upstream clone, compared with the tree I tested in Round 2 (Round-2 patch plus my fix-up) | identical, file by file | same |
| Difference between the Round-2 patched tree and the Round-5 patched tree | exactly the hunks of my fix-up (`d3a1a699…`): 35 changed lines in `qtunnel-setup` and `qubes-tunnel.service`, nothing else | same |
| Best-effort wording in the commit message | present (quoted below) | same |
| Best-effort wording in `SUMMARY.md` row 3 | present: "best-effort filter — untrusted profiles still require review"; repeated under "Verification Scope and Caveats" and in the user self-check | `snapshot/SUMMARY.md` |
| Pre-fix log runs all three parts | yes: 18 failed and 11 passed checks, exit 1 | `snapshot/logs/qubes-tunnel-pre-fix.log` |
| Post-fix log runs all three parts | yes: 0 failed and 29 passed checks, exit 0 | `snapshot/logs/qubes-tunnel-post-fix.log` |
| Same test on my own clones | same exit status; same text, except one line in another position in the post-fix log | `logs/20-rerun-lane-tests.progress`, `logs/21-compare-logs.txt` |

The closing paragraph of the commit message reads:

> This is a best-effort filter of known script-hook, include, and library-loading directives. It cannot be shown to be complete, and a profile from an untrusted VPN provider still requires review before use.

What the three parts show, before and after the patch:

| Part | Unpatched | Patched |
|---|---|---|
| 1. Packets from the client qube, stock 4.3 nftables firewall | firewall, connect and disconnect scripts exit 1; after the firewall script, 0 packets outside and 0 inside the tunnel in every phase | the scripts exit 0; 0 outside; 6 and 7 inside while connected |
| 2. Hostile profile lines with real OpenVPN 2.6.20: `route-up`, `--route-up`, `"route-up"`, vertical-tab indent, byte-order mark, `config`, `setenv BASH_ENV` | 7 run as root | all blocked |
| 2. `setenv opt route-up`, `setenv LD_PRELOAD`, `providers FILE`, `pkcs11-providers FILE` | 4 run as root | all blocked |
| 2. Runtime config readable by the unprivileged user | yes | no |
| 2. Ordinary lines (`client`, `remote`, `setenv opt block-outside-dns`, `setenv CLIENT_CERT 0`, `providers legacy default`) | kept | kept |
| 3. WireGuard socket without a mark | 1 packet leaves `eth0` | 0 packets |
| 3. WireGuard socket with mark 51820 | 1 packet | 1 packet |
| 3. Pushed DNS `010.8.000.1` plus `10.8.0.1` | no DNAT at all (scripts fail) | `dnat to 10.8.0.1` only |

So the pre-fix log now fails for real reasons, in every part.

### 2.2 `qubes-remote-desktop.patch`

| Check | Result | Log |
|---|---|---|
| Diff body (from the first `diff --git` line to the end) compared with Round 2 | byte-identical: 3 files, 3 lines added, 3 removed | `logs/04-remote-desktop-patch.log` |
| Tree after `git am`, compared with the Round-2 tree | identical | same |
| The word "dom0" in the commit message | gone | same |
| New wording | "the VNC listeners on Fedora qubes bind to localhost only (Debian's wrapper already defaults to localhost; default Qubes in-qube firewall rules block external access unless opened)" | same |
| Agrees with `SUMMARY.md` row 6 and `WITHDRAWN_E3.md` | yes: Fedora only, blocked by the default firewall, not dom0 | `snapshot/` |
| Lane's "byte-identical to Round 1" check for this patch | removed from `tests/test_00_git_am_verify.sh`, as it had to be | `snapshot/tests/` |

### 2.3 The other eight patches, checksums, logs, leftovers

| Check | Result | Log |
|---|---|---|
| Eight other patch files compared with the Round-2 files I passed | 8 of 8 byte-identical | `logs/01-checksums-and-identity.log` |
| `patches/SHA256SUMS.txt`, `sha256sum -c --strict` | 10 of 10 OK | same |
| Root `SHA256SUMS.txt`, `sha256sum -c --strict` | 105 of 105 OK | same |
| Files in the lane (without `work/`) that the root list does not cover | only `SHA256SUMS.txt` itself | same |
| All 10 patches: fresh clone from the upstream URL, `git apply --check`, `git am --whitespace=error`, author, trailer, one commit, `git diff --check` | 10 of 10 | `logs/02-apply-check.log` |
| Upstream default branch today equals the commit in `upstream-refs-2026-12-09-204repos.json` | 10 of 10 | same |
| The 20 pre/post logs: line 1 names the repository, pre or post, and the full commit id; a `# test:` line with a UTC date; last line `# exit status:` | 20 of 20 | `logs/05-log-headers.log` |
| Pre-fix logs end with exit status 1, post-fix logs with 0 | 10 of 10 and 10 of 10 | same |
| The tree id each post-fix log names equals the tree I get from `git am` of today's patch; the base id equals upstream | 10 of 10 | `logs/06-logs-bound-to-patches.log` |
| Every log is newer than the patch it tests | yes; the two changed patches are from 04:50 UTC, their logs from 05:04 to 05:10 | same |
| Lane tests re-run unchanged on my own clones | same exit status 20 of 20. The text is the same except one line in another position (tunnel post-fix) and the package-download progress lines of the i3-gaps build | `logs/21-compare-logs.txt` |
| `.scratch-oldlogs/` | gone; no `.scratch*` path anywhere outside `work/` | `logs/01-…` |
| Secrets, tokens, private keys, AWS addresses, instance ids, lab host names in `patches/`, `SUMMARY.md`, `WITHDRAWN_E3.md`, `logs/`, `tests/` | none | `logs/07-secret-and-name-scan.log` |
| Host kernel string in the logs | replaced by `<host-kernel>` | same |

### 2.4 Do the pre-fix logs fail for the claimed reason?

| Patch | What the pre-fix log shows on the unpatched tree | Genuine? |
|---|---|---|
| Mirage firewall | 12 failed checks in three of the four steps (the formatting step passes): UDP to `8.8.8.8:4444` forwarded under a DNS-only rule, 3 frames from qube A arrive at qube B, rules after a gap ignored, main loop dead on an assertion, inbound NAT half left, hostile release text in rendered dom0 commands | yes |
| Split-git | 24 failed checks in all 4 steps: every fetch refused, forged ref created twice, `-T` handed to qrexec, `git.List ..` lists the tag of `~/.git`, a symlink escapes `~/QubesGit` | yes |
| Tunnel | 18 failed checks in all 3 parts (table in 2.1) | yes, with two exceptions named in section 4 |
| Bridge add-on | on 4.1.36 the event loop is frozen and the handler has not returned after 11 s | yes; the log stops after this first part |
| i3-gaps | custom label 12 and a missing label are painted in dom0 colours | yes |
| Remote desktop | both units listen on `0.0.0.0` and `[::]`; the Debian package does not pull in `x0vncserver` | yes |
| qmenu | rows marked `pre` now run a clean export of the upstream base; a layout starting with `-` reaches `qvm-run` | yes |
| Screenshot tool | upload exits 1 without ImageMagick and for `debian-12.1` | yes |
| Split-browser | `mawk` syntax error, missing `gawk` dependency, traceback in the X11 helper | yes |
| Keyring | `make prereqs` passes without a container engine, fixed `/tmp` name, branch with `/` fails, the CI step passes for the old `f37` path | yes |

One thing to know when reading the split-git pre-fix log: the four rows "revoked or expired key … refused" read PASS on the unpatched tree. Upstream as shipped refuses every fetch, so it also refuses these. The same log shows plain `gpgv` exiting 0 for all four keys. That such tags are accepted once a fetch works was shown in Round 1 and in my Round-2 log (`verify-fable-e3-r2/logs/52-splitgit-e2e-base-shim-deb13.log`).

### 2.5 Is the i3-gaps test repeatable now?

The `configure` crash is fixed. In Round 2 three of my first four runs died there. This round `configure` passed in all 36 runs of the live part (`logs/30-*`, `logs/31-*`, `logs/32-*`, and the two re-runs of the whole test).

One smaller problem is left. It is in the test, not in the patch.

| Live part, run on this host under load | Good runs | Runs where i3 was not running |
|---|---|---|
| Whole lane test, unchanged, once per tree (`work/lane-rerun/logs/`) | 2 of 2 | 0 |
| Unpatched tree, lane script unchanged (`logs/30-i3-live-pre-*`) | 4 of 5 | 1 |
| Patched tree, lane script unchanged (`logs/30-i3-live-post-*`) | 5 of 5 | 0 |
| Unpatched tree, lane script plus a dump of i3's own log (`logs/31-*`) | 11 of 12 | 1 |
| Unpatched tree, same with a longer, checked wait for Xvfb and i3 (`logs/32-*`) | 11 of 12 | 1 (stopped early, marked "no result") |

In every good run the colours are the ones in the lane's logs: custom label 12 is painted in dom0 colours before the patch and red after it; the standard labels keep their colours.

In the three bad runs (3 of 30 on the unpatched tree, 0 of 6 on the patched tree) i3 ended at start with "i3: Cannot open display", although Xvfb was running and had answered `xdpyinfo` just before. Without i3 nothing is painted, every window reads `#000000`, and the test fails. I saw it only on the unpatched tree, but I ran that tree five times as often; nothing suggests that the patch matters. I did not establish the cause. One guess did not hold: 1000 times "one X client leaves, the next connects at once" gave no failure, with or without `-noreset` (`logs/33-i3-xvfb-reset-race.log`). A second probe with overlapping clients was too slow on the loaded host; I stopped it without a result.

Why it matters: such a run of the unpatched tree fails for the wrong reason. The lane's own pre-fix log is a good run ("i3 still running: yes", dom0 colours for label 12), so the published evidence is right.

Suggested change, test only and not blocking: stop with "no result" when i3 has not started, and try again. My copy `tests/i3/i3-live-waitfix.sh` does the first half (three changed lines).

## 3. The Round-2 checklist, item by item

Numbers are those of section 5 of `verify-fable-e3-r2/review.md`.

| # | Round-2 item | Round 5 |
|---:|---|---|
| 1 | Tunnel: apply the fix-up; do not call the filter complete | Done (2.1). One sentence of `SUMMARY.md` row 3 now says more than the logs show (section 4) |
| 2 | Remote desktop: dom0 wording in the commit message | Done (2.2) |
| 3 | `SHA256SUMS.txt` stale and incomplete | Done: 105 of 105, every file listed |
| 4 | Mirage, split-git and tunnel pre-fix logs stop before the claimed bugs | Done: all steps run, each failed check is a line (2.4) |
| 5 | i3-gaps test fails at random in `configure` | Done for `configure`: it now runs under `setarch -R`, and a failed run prints its output. Repeat results in 2.5 |
| 6 | Bridge add-on "4.3.53" test ran on the lab's patched 4.4.1 tree | Done: the test exports tag `v4.3.53` with `git archive` and checks the version file. The tag commit `16d5a733…` is the one upstream publishes |
| 7 | `.scratch-oldlogs/` | Done: removed |
| 8 | "Built twice" has no build log or script in the lane | **Not done.** Row 1 still says "built twice"; the lane has no build log, and its test only reads the hash file. The statement is true: I built the identical patch twice in Round 2 (`verify-fable-e3-r2/logs/10-mirage-unikernel-build-run1.log`, `…-run2.log`) |
| 9 | Eight logs without header and exit status | Done: 20 of 20 uniform |
| 10 | qmenu rows `pre` and `post` were the same tree | Done: `pre` is a clean export of the upstream base |
| 11 | Tests need images and paths that exist only on the lab host | Done as text: `SUMMARY.md` now says the test scripts are bound to the lab and will not run elsewhere |
| 12 | Model names and lab paths in `tests/` | Not needed for `tests/`, which stay in the lab. See the note on the root `SHA256SUMS.txt` in section 4 |

The four "worth one edit" notes of Round 2: split-browser now reads "Fedora 42–43, 44 in testing"; the keyring row names the repository that has the `staging` and `dev` branches; the kernel string is gone from the logs. The Mirage drop reason still says "by default" (patch unchanged, not blocking).

## 4. What still needs an edit

None of this changes a patch verdict. Item 1 should be fixed before `SUMMARY.md` is published; the rest is optional.

**1. `SUMMARY.md` row 3 names two gaps of the unpatched filter that the logs do not show.** The sentence says the unpatched profile filtering "missed … quoted/backslash-escaped names … NUL-split lines".

| Phrase | What the lane's own pre-fix log shows on the unpatched tree | My run |
|---|---|---|
| backslash-escaped names | `r\\oute-up CMD (backslash in name) -> blocked` | OpenVPN 2.6.14 and 2.6.20 ignore a line whose directive name contains a backslash ("Bad backslash usage"), in three positions (`logs/14-tunnel-backslash-direct.log`, `logs/11-…`) |
| NUL-split lines | `NUL-split line, route-up at byte 256 -> blocked (openvpn option error)`, and in part A "PROFILE DROPPED" | same on my clone (`logs/12-tunnel-hook-probe-pre-f42.log`) |

Upstream's `grep` treats a profile with a NUL byte as a binary file and writes none of its lines, so nothing runs (seen in the Fedora 42 test image). The NUL problem belonged to the Round-2 version of the lane's own `awk` filter. Proposed edit: take both phrases out of the list of what the unpatched filter missed. They can stay in the description of the new filter (it removes NUL bytes and ignores backslashes when it compares names).

Proposed sentence for row 3 (it also takes in items 2 and 3 below):

> In addition, OpenVPN profile filtering missed `--option`, quoted names, UTF-8 BOMs, nested `config` files, further script hooks such as `route-up`, `setenv opt <hook>` prefixes, `setenv BASH_ENV`/`PATH`/`LD_PRELOAD` overrides, and shared objects loaded by `providers` or `pkcs11-providers`. On the legacy iptables path, a pushed DNS address with leading zeros (`010.8.000.1`) was read as octal.

The next sentence of the row, which lists what the patched filter removes, can keep "backslashes" and "NUL-split lines": that is what the new filter does.

Two FAILED lines of the tunnel pre-fix log have the same background: "strips: NUL-split line" and "010.8.000.1 refused". They fail because the unpatched scripts drop the profile and install no DNAT on nftables. The log says so in the lines above them, so the log is honest and needs no change.

**2. `dns-updown` is not an OpenVPN 2.6 directive.** The commit message and `SUMMARY.md` call `tls-crypt-v2-verify` and `dns-updown` "OpenVPN 2.6 hooks". OpenVPN 2.6.14 and 2.6.20 answer "Unrecognized option" to `dns-updown` (`logs/16-tunnel-dns-updown-direct.log`). Filtering the name is harmless and useful for later releases. Suggested wording: "the hook `tls-crypt-v2-verify` and, for later OpenVPN releases, `dns-updown`".

**3. The octal claim is true, but only my run shows it.** With iptables 1.8.7 (Debian 11, both back ends) and the layout of Qubes 4.1, the unpatched `qtunnel-connect up` turns a pushed `010.8.000.1` into `DNAT --to-destination 8.8.0.1`. The patched script ignores the address with a warning (`logs/15-tunnel-legacy-octal-deb11-*.log`). With iptables 1.8.11 the unpatched script stops with "Bad IP address" instead (`logs/10-…`). Suggested: add "on the legacy iptables path" to the sentence.

**4. `setenv PATH` is named in row 3 but has no row in the lane log.** My run: unpatched, a program shipped next to the profile runs as root; patched, blocked (`logs/11-tunnel-claim-rows-*.log`).

**5. "Built twice"** (item 8 of section 3): add the two build logs or name where they are.

**6. If the root `SHA256SUMS.txt` is published,** note that 71 of its 105 entries are `tests/` files that stay in the lab, and 18 of those paths contain a model name (`tests/mirage_pipeline_carbon/`, `tests/mirage_pipeline_fable/`). A list of the published files only would avoid both. `patches/SHA256SUMS.txt` is already right for the patches.

**7. `SUMMARY.md` links to 21 files under `logs/`.** All 32 link targets exist in the lane. The 21 logs contain no lab path, no model name and no address, so they can be published with it. If they are not, the links have to go.

## 5. Corrections to my own Round-2 review

Three statements of `verify-fable-e3-r2/review.md` were not tested when I wrote them. I tested them now.

| Round-2 statement | What the test shows |
|---|---|
| Section 4.3: "upstream's filter stopped none of this either" | True for four of the five kinds (`setenv opt <hook>`, `setenv LD_PRELOAD`, `providers FILE`, `pkcs11-providers FILE`). Not true for the NUL-split line: on the unpatched tree nothing runs (`logs/12-…`, `logs/13-…`) |
| Section 4.3 table: "OpenVPN 2.6 hooks … `tls-crypt-v2-verify`, `dns-updown`" | `dns-updown` is unknown to OpenVPN 2.6.14 and 2.6.20 (`logs/16-…`) |
| Round-2 `SUMMARY.md` already said "quoted/backslash-escaped names" | I did not check or flag it then. It does not hold (section 4, item 1) |

The Round-2 verdicts do not change. The fix-up I delivered is still the right change: the NUL handling is needed by the `awk` filter, whatever upstream's `grep` did.

## 6. Limits of this sign-off

- No test ran on a live Qubes system. Nothing here is a live proof.
- This round was a sign-off of integration, not a new audit. For the eight unchanged patches the Round-2 results stand because the files are byte-identical; I re-ran the lane's tests on them and added no new probes.
- Tunnel: containers with network namespaces and the stock 4.3 firewall files. The new probes ran on Fedora 42 (OpenVPN 2.6.20); the backslash and `dns-updown` checks also on Debian 13 (OpenVPN 2.6.14). The octal run used a Debian 11 container with `iptables` installed from the network and hand-made chains in the layout of Qubes 4.1, not a Qubes 4.1 qube.
- I tested a list of spellings, not every OpenVPN option. The filter is best-effort, as the patch now says.
- i3-gaps: `qubes-guid` was not run.
- I reviewed no public file. I looked once at the file list of the public repository (GitHub API, about 05:35 UTC): `advisories/02-outside-threat-model-worth-fixing/` ended at number 56 then, so the edit of section 4, item 1 can still be made before this text goes public.
- I did not review the "sanitized review files" mentioned in the request; they are not in the lane directory.
- A second review by a different model family is still required by the standing rules. This file is one review only.

## 7. Files

| Path (under the review directory) | Content |
|---|---|
| `review.md` | this file, built by `review-src/build.sh` |
| `snapshot/` | copy of the lane directory as reviewed |
| `logs/01-*` to `08-*` | checksums and patch identity, apply checks, fix-up integration, remote-desktop patch, log headers, logs bound to patches, secret and name scan, pass and fail counts |
| `logs/10-*` to `17-*` | tunnel probes of this round |
| `logs/20-*`, `21-*`, `work/lane-rerun/logs/` | the lane's tests re-run on my clones, and the comparison |
| `logs/30-*` to `33-*` | repeated i3-gaps live runs and the Xvfb probe |
| `logs/99-lane-untouched-check.log` | the lane directory before and after this review |
| `tests/` | every script I added or adapted |
| `work/clones/<repo>` | fresh upstream clone with the Round-5 patch applied |

Housekeeping: the lane directory, `/srv/qubes-lab/repos`, the tracker and dom0 were not modified. No container of this review is left running. I built no container image.
