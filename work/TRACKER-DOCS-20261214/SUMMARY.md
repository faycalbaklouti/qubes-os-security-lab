# TRACKER-DOCS-20261214: tracker brought up to date (12 Dec 21:15 to 14 Dec 05:20 UTC)

The public tracker now reflects what went public between the last README change (12 Dec 21:15 UTC) and 14 Dec 05:20 UTC. It also has a generated page of every issue and PR the audit opened, and a script that refreshes it. Source of truth: `/tmp/opencode/completion-20261212/ACTIONS.md` lines 414-508 (read whole) and the GitHub API.

## Commits on main

| Commit | What |
|---|---|
| `5ba1b19` | `tools/refresh_submissions.py` (stdlib, token from `GITHUB_TOKEN` or `/home/user/ghub`, never printed) and the generated `docs/submissions.md` (281 items: 169 PRs, 112 issues); `check_index.py` leaves the generated page out of its hand-kept issue inventory |
| `778c95c` | README, advisories 02/03/20/57/62 and the folder-02 index, WORKAROUNDS section 25, proofs index, submission manifest, not-sent page, triage README, gate inventory plus the snapshot `github-issues-2026-12-14.json` |
| `ae641e8` | Not-sent page and 12 Dec coverage page: the RFC mails that went out on 12 and 13 Dec marked as sent |

Author and committer for all three are `faycalbaklouti <133955468+faycalbaklouti@users.noreply.github.com>`. The shared checkout `/srv/qubes-lab/tracker` commits as `l2e`, so the commits were made in this lane's shallow clone with `-c user.name/-c user.email` and moved into the shared checkout while holding `.tracker.lock`. They were fast-forwarded, or cherry-picked when origin had moved (both pushes: `58edf0d..778c95c`, `a20963d..ae641e8`). `gate_push.py` then ran with no message, so it ran all its checks and pushed. Gate output: `check_index.py` PASS (84 linked issues), `test_index.py` 10 passed, `secret_scan.py` PASS, exact-secret scan 0 hits.

## What changed and why

- **README:**
  - A dated note at the top.
  - New section 1c, "New security findings sent on 14 December", with 5 rows.
  - The 14 Dec security-grounds wording added to ranks 1, 2, 7, 8 and 9 and to the 1b USB keyboard row.
  - The 1b status line re-checked: all still open, and the maintainers have labelled `#11404` and `#11406` `security`.
  - Section 2 rows updated: 76 (Mirage: palainp's #243/#244 tested, our #242 closed), 79 (Mirage #241 merged, dnshole#13 closed for palainp's #14, privleap#12 closed), 89 (RemoteVM live verdicts, #263, H02-03 patch part withdrawn).
  - Section 3 links the submissions page.
  - No counts changed: no new advisory files and no new verified patch files.
- **Advisory 20:** a live-verdict box (13 Dec). Only H02-01 part A is a security problem (qrexec#263). The H02-03 patch part and the "relay can bypass `relay-vm dom0 deny`" claim are visibly withdrawn, and the severity and fix rows are marked superseded.
- **Advisory 57:** a status box for palainp's #243/#244 (tested on bare metal), our #242 closed, and #241 merged.
- **Advisory 62:** the upstream line re-checked against the API, now "checked 14 December". Updated there: #240 closed, #241 merged, dnshole#13 closed, privleap#12 closed, ansible-qubes #22/#23 closed and merged (on 12 Dec, already stale before the cut), mirage-qubes#84 split with #85 opened, and the ssh-agent#20 revision. Table rows 7, 10 and 20 got their upstream and live status.
- **Advisories 02 and 03, folder-02 index, not-sent page:** pointers to #11412 / qubes-mgmt-salt#50. The 03 note says the fix also gives each run its own disposable, which covers the shared-prefix case.
- **WORKAROUNDS:** a new section 25 with four self-checks:
  - 25.1: `qvm-ls --raw-list | grep '^disp-mgmt-'`, and removing the qube.
  - 25.2: the LVM devices-file check (`grep -E "@crypt|IDTYPE=loop_file"`, `lvmdevices --deldev`) on upgraded installs, and `lvmdevices --adddev` on Btrfs installs.
  - 25.3: shut an HVM down before changing its net qube.
  - 25.4: explicit deny rules for RemoteVMs.

  Each uses only commands that were run in the proof records. The section is also linked from table A and from section 3.
- **proofs/README.md:** 18 rows that said "PR planned" now name the opened PR or issue, and 7 rows for merged or closed PRs carry their state.
- **Submission manifest:** a new section "Late 12 December to 14 December 2026". It holds the 9 RFC mails since 12 Dec 21:06, none of which were recorded in the tracker before, and 15 comment, review and test-result entries with links.
- **Gate:** `EXPECTED` gains 11412, 11413, 3437, 10558, 11050, 11352 and 11402 (the threads linked from the manifest). The new snapshot `github-issues-2026-12-14.json` holds 84 issues in the format of the 12 Dec snapshot, and `docs/submissions.md` is exempt. Each commit passes `check_index.py` on its own.
- **Coverage and not-sent pages (third commit):** the viridian, HPET, PoD, xenvif, netfront and netback RFCs and VT-d 0/2+1/2 are now marked sent. VT-d 2/2 and the seven other Xen kits are stated as still unsent.

## Rows added (README section 1c, in rank order)

1. qubes-issues#11412 + qubes-mgmt-salt#50 `[sec:mid]`: a qube named `disp-mgmt-<target>` from a backup restored with `--paranoid-mode` gets root in `<target>` on the next qubesctl run.
2. qubes-core-admin#1029 `[sec:mid]` (user report #6829): changing the netvm of a running HVM without a PV network driver doesn't move its traffic.
3. qubes-core-qrexec#263 `[sec:mid]` (fixes #10914): RemoteVM calls can be sent to another RemoteVM behind the same relay (opt-in RemoteVM only).
4. qubes-dist-upgrade#26 `[sec:mid]`: upgraded systems with ephemeral volatile volumes; a compromised sys-net can block starting and creating qubes (only the DoS was shown).
5. qubes-issues#11413 `[sec:low]`: Btrfs installs that later add an LVM pool; a qube can block that pool (only the DoS was shown).

## Left out of the README tables, and why

- **11 new PRs for user-reported bugs** (core-admin-client #547/#548, core-agent-linux#716, linux-utils#157, qubes-manager #485/#486, desktop-linux-manager#368, mgmt-salt-dom0-qvm#43, desktop-linux-xfce4#39, gui-daemon#201, Whonix/whonix-firewall#23) and the design-question issue mirage/mirage-qubes#85. None is a security finding, so they are on the submissions page only, with a count in the dated note.
- **The RFC mails** get no README rows: the manifest lists them, and their findings are already covered by existing advisories and coverage pages.
- **Proof records published by other lanes with nothing posted upstream** (x11vnc `-localhost` live run, #254 keyring revision, stubdom XSA audit, ZFS v2 record, the #8867 record pushed at `a20963d`): these are already indexed in `proofs/README.md` by their lanes.
- **No new advisory files.** The 5 new findings follow the 12 Dec precedent (a README table plus proof records), so "65 reports" and "73 advisories" stay true.
- **The Xen device-model items still under the embargo check** (EXP-U19) are not public, so nothing was added for them.

## Verification

- GitHub-rendered HTML at `778c95c` and `ae641e8`: all new anchors exist (README 1c, WORKAROUNDS 25 to 25.4, manifest section), and every table in the 14 changed Markdown pages has uniform rows. Section 1c is 5 rows of 4 cells; the submissions page tables are 237, 13 and 31 rows.
- A second generator run in the lane clone at `778c95c` (token over ssh stdin) printed `docs/submissions.md unchanged (281 items)`, with `git status` clean. The tool rewrites the page only when something changed, so even the timestamp stays the same.
- Added lines were scanned for lab identifiers (IP addresses, instance IDs, host names): none found.

## Follow-ups

- **No recurring job is registered** (`automations.json`, `ops_sync.py` and `ops/RESUME.md` are untouched). A job would run `python3 tools/refresh_submissions.py` in `/srv/qubes-lab/tracker` under `.tracker.lock`, then `gate_push.py "docs: refresh the submissions page"` when `git status` shows the page. The token comes from `GITHUB_TOKEN`; aws has no `/home/user/ghub`.
- **The generator names the graphics project's owners** (`dfmbrollins`, `flightlessmango`, `boykopovar`) to leave them out. A repository of that project under a new owner would show up on the page until it is added.
- **Any curated page that links a new qubes-issues URL** needs `EXPECTED` and a fresh snapshot in `check_index.py`, as done here.
- **VT-d patch 2/2 and seven Xen staging kits** are still unsent (mail queue).
- **Lane clone:** `/srv/qubes-lab/runs/completion-20261212/TRACKER-DOCS-20261214/tracker` (shallow; its last commit `03d5285` is the copy of `ae641e8` from before the cherry-pick) can be deleted.

## Addendum, 14 December: advisory 05 reworded (item from the catch-up judge)

| Commit | What |
|---|---|
| `c1d52c2` | Restores the #11352 RPM-run proof record that another publish had replaced |
| `b6b490d` | Advisory 05 and related pages: a documentation mismatch, not a leak |

Both were pushed as `ae641e8..b6b490d` through `gate_push.py` under `.tracker.lock`, authored and committed as `faycalbaklouti`. Gate output: `check_index.py` PASS (84 linked issues), `test_index.py` 10 passed, secret scan PASS (23 paths), exact-secret scan 0 hits.

### Why

Our reply on QubesOS/qubes-issues#11352 (`issuecomment-7687829732`, 04:41 UTC) agreed with the reporter on three points:

- The issue is the mismatch between the firewall documentation, which says a stopped service fails closed, and what `qubes-firewall.service` does when it is stopped or restarted.
- No attacker is involved, because stopping the service takes root in the firewall qube.
- Code or documentation is the maintainers' call.

The tracker still framed the behaviour as a leak.

### What changed

- **Advisory 05:**
  - It has a new title and a "Corrected 14 December 2026" box saying what changed and why.
  - Its upstream line is re-checked, and now includes our 05:13 reply and ryrona2's start-up question, which has not been tested yet.
  - The severity line now says there is no security impact, and the threat-model and impact lines no longer read as a leak.
  - The fix and workaround sections say they apply only if the documented fail-closed behaviour is wanted, and give the trade-off: with the patch, stopping the service blocks new connections.
  - The measured results and traces are unchanged, and the file name is kept so links keep working.
- **WORKAROUNDS section 9:**
  - It is now titled "Firewall rules not applied while `qubes-firewall` is stopped or restarting" and has the same correction note.
  - An `<a name>` keeps the old anchor working, and the link from section 8 was updated.
  - "Source fix (not live-tested)" had been wrong since the 12 Dec bare-metal RPM run. It now gives that result.
  - Its table-A row moved from 8th place to last.
- **Index rows and other pages:**
  - The folder-02 index row is reworded and moved to just above the retracted entry.
  - The corrected wording is now used in proofs index row 150, the proof page (a correction note), the Trace 01 label note in `traces/README.md`, the Devuan audit's comparison with upstream, and the README's dated note.
  - The manifest gains the 05:13 reply.
- **Found while doing it:** commit `1bca169` (12 Dec 15:33, another lane's publish under the same folder name) had replaced the `b9d14f2` proof record. That record is the one the advisory and the upstream comment cite (patched RPM: 6 and 8 packets with the released package, 0 with the patch), and the patch file was replaced with it. `c1d52c2` restores those files and keeps the other run as a second section of the README.

### Verification

On the GitHub-rendered pages at `b6b490d`, the new section 9 anchor exists and the old name is kept. Every table in the 8 rewritten pages and in the proof page has uniform rows. The restored files contain no lab host names.

### Left as they are

- **Historical pages:** the first-pass audit pages (`audit/README.md`, `audit/phase2/vpn-netvm-leaks.md`) and the review ledgers keep their leak wording. They are historical, and they already point to the reviewed advisory.
- **Patch file name:** `qubes-core-agent-linux-firewall-leaks.patch` keeps its name because pages link to it.

### Follow-ups

- **Proof publishing:** `publish_proof.py` let a second publish overwrite an existing proof folder. Refusing to publish when a folder with that name already exists would prevent a repeat.
- **Start-up ordering:** the check promised on #11352 at 05:13 has no result yet.
