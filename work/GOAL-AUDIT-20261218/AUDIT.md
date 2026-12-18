# GOAL-AUDIT-20261218: the 17 Dec goal criteria against the state at 02:40 UTC on 18 Dec

Read-only audit. Nothing was fixed, queued, posted or published. R = `/srv/qubes-lab/runs/completion-20261212` on the lab host (aws). Transcript counts are finished assistant `message_end` events in `/srv/lanes/<LANE>/out.jsonl` and its `attempt-*` copies on aws2, by provider and model (counter: aws2 `/srv/lanes/GOAL-AUDIT-20261217/scratch/count_models.py`, unchanged; errored or aborted turns counted apart). Tracker = `/srv/qubes-lab/tracker`; its origin/main equalled GitHub's `main` when checked (`git ls-remote`, f852cad9f at 02:24Z). The scans ran at f852cad9f, and the `work/` checks were repeated at ae6c33ef1 (02:34:49Z), after the work_sync push.

| Criterion | Result | Open or in-flight items |
|---|---|---|
| A1 coverage map | MET | none (one stale intro sentence in section 7, cosmetic) |
| A2 ranked gaps reviewed and verified | MET | none |
| A3 every lead cross-family | MET | record caveat: ENTRY-XEN FINDING-01 and LEAD-01 rest on the Gemini first verifier's AMD run |
| A4 confirmed security findings submitted or held | IN FLIGHT | EXP-U67-01 (EXP-U67-MAIL-REV-20261217); two record gaps |
| A5 EXP-U36-01 to -06 live verdict | MET | none |
| A6 new repositories cloned and refreshed | MET | none |
| B1 ops/ complete and current | MET | workstation files not checkable from aws2; a stale `dom0` ssh alias on aws2 |
| B2 REPRODUCE.md by a Claude writer | MET | the writer record is the orchestrator's own memory note |
| B3 scan of origin/main clean | OPEN | four of our lab-host addresses in `work/ops-stage/`; the lab host's EC2 host name in one `work/` script |

## A1. Coverage map (`R/COVERAGE-GAPS-20261217/PLAN.md`, 100,241 bytes, last edit 18 Dec 01:54Z)

Result: MET.

- Section 1 has rows 1 to 98, each with one of the five ratings in its current column ("17 Dec 23:15") and an evidence line. My count: covered 96, hardware-only 1 (row 5), tracker-only 1 (row 93), partly 0, uncovered 0. R4.4 and `main` features are rows 32, 33, 40, 41, 95, 97 and 98.
- Sections 2.1 (80 lines) and 2.2 (47 lines) now use the five ratings, with the old label in brackets. All 127 lines parse as `covered (...)`. The mapping was proposed by COVERAGE-A1-UNLISTED-20261217 (Opus 5.5, 23 messages) and confirmed by its Gemini verifier (Gemini 4 Neon, 24).
- Recount against the GitHub API (anonymous, 5 calls at 02:2xZ), matching clones by origin URL:

| Org | Active | Cloned | Not cloned | Not cloned and without a PLAN.md line |
|---|---:|---:|---:|---|
| QubesOS | 202 (220, 18 archived) | 178 | 24 | none |
| Whonix | 28 (30, 2 archived) | 17 | 11 | none |
| Kicksecure | 85 (92, 7 archived) | 51 | 34 | none |

The three repositories the 17 Dec audit found without a line (`qubes-template-whonix`, `qubes-template-kicksecure`, `anon-connection-wizard`) have one now.

- Section 7: the status column of all six chains has results and model counts, and a follow-up table lists the evening lanes. The intro sentence still says "the `-ver` lane dirs hold only their `lane.conf` so far", and the line under the table still says "No row of section 1 changes until a chain and its verifier finish". Both are stale but harmless. Next action (optional): delete the two sentences in the next map update.

## A2. Every ranked gap has a finished review and a cross-family verifier

Result: MET.

| Rank | Gap | Finder (STATUS, finished messages) | Verifier (STATUS, finished messages) | Cross-family |
|---:|---|---|---|---|
| 1 | EXP-U67 | done: Gemini 4 Neon 63, Carbon 18 | EXP-U67-ver: Opus 5.5 143 (+5 over ai-gateway-anthropic), GPT 6.3 Astra 38. STATUS `blocked: superseded by EXP-U67-MAIL-REV-20261217` (23:21Z): its verdicts (SUMMARY.md) stand, and only the mail moved to a fresh writer | yes |
| 2 | EXP-U68 | done: Opus 192 | done: Gemini Neon 32 | yes |
| 3 | EXP-U69 | done: Opus 180, Gemini Neon 37 | done: Gemini Neon 31 | yes for the live part |
| 4 | EXP-U70 | done: Opus 159 | Gemini Neon 54, Carbon 9; STATUS `blocked` because the Gemini session may not write the README. EXP-U70-VER-README (Opus 22, done) wrote it, and PLAN.md section 5 records that | yes |
| 5 | EXP-U71 | done: Gemini Neon 79 | done: Opus 102 | yes |
| 6 | EXP-U72 | done: Opus 532 | done: Gemini Neon 38 | yes |
| 7 | EXP-U73 | done: Gemini Neon 219 | done: Opus 91 | yes |

Hardware-only: row 5 keeps its reason for the Intel hybrid part, with no host. HW-AMD1BM-20261217 (Opus 246, done 00:00Z) ran the AMD parts of rows 1, 3 and 5 on amd1bm. HW-AMD1BM-20261217-ver (Gemini Neon 39, done 00:18Z, its own live runs) confirmed every check. Row 11 stays hardware-only: the host has no BMC virtual USB device, and its xHCI passthrough resets match qubes-issues#8322. PLAN.md section 3.1 lists the hardware for each remaining row. The map matches all of this: rows 1, 3, 5 and 11, section 3.1 and section 7.

ENTRY chains (not ranked, but the map has to match):

| Chain | Finder | Verifier |
|---|---|---|
| ENTRY-QREXEC | done, Opus 77 | done, Gemini Neon 42 |
| ENTRY-GUI-AUDIO | done, Opus 196 | -ver `blocked: superseded` (Gemini Neon 50, Carbon 2, stalled); -ver2 done 23:43Z, Gemini Neon 34 |
| ENTRY-XEN | done, Opus 169 and Gemini Neon 50 after an Opus decline | -ver done but invalidated (Gemini Neon 59, Carbon 23, Opus 5); -ver2 done 22:47Z, Opus 66 |
| ENTRY-VMDATA | done, Opus 85 | done, Gemini Neon 16 |
| ENTRY-ADMINAPI | done, Opus 97 | done, Gemini Neon 36 |
| ENTRY-UPDATES | done, Opus 119 | done, Gemini Neon 65 |

## A3. Every lead confirmed or refuted by a verifier of another family

Result: MET, with one record caveat.

The leads that were open at 21:54Z now have cross-family verdicts:

| Lead | Found by | Verdict by | Verdict |
|---|---|---|---|
| ENTRY-XEN FINDING-02 (`@releaseDomain` readable on R4.4) | Gemini (finder after the Opus decline) | ENTRY-XEN-20261217-ver2, Claude Opus 5.5, live on nested R4.4 with a bare-metal R4.3.2 control | mechanism confirmed, security grounds not: intended upstream design, metadata only, `bug:low`, tracker note. ENTRY-XEN-F02-WRITER-20261217 (Opus 102) did not submit it |
| ENTRY-XEN FINDING-03 | Gemini | ver2 (Opus), live crash of the shipped R4.4 xenstored | confirmed, duplicate of our 11 Dec xen-devel RFC |
| ENTRY-GUI-AUDIO L1, L1b, L2, L3, N1 to N4 | Opus | -ver2 (Gemini Neon), source | all confirmed, none security; L2 corrected. Its 10 inventory omissions were read and found clean |
| EXP-U70-ver-NEW-01 gntdev overflow | Gemini | LEFTOVER-XFAM-20261217 (Opus 26), live on perf2bm | confirmed, wider scope, `bug:low` |
| EXP-U72-ver-N1 | Gemini | LEFTOVER-XFAM (Opus), live | confirmed, `bug:low` |
| EXP-U71-N02, cr2 part | Gemini | LEFTOVER-XFAM (Opus), FRED spec and source | refuted |
| ENTRY-VMDATA-ver `mic.py` note | Gemini | LEFTOVER-XFAM (Opus), live | confirmed, `bug:low` |
| HW-AMD1BM checks 1 to 4 | Opus | HW-AMD1BM-ver (Gemini Neon), live | all confirmed; check 1 duplicates #11369 and advisory 77, the MSI-X results duplicate the 17 Dec mails, check 4 is `bug:mid` reliability |
| EXP-U36 06 (c) | lane run by Opus | separate GPT 6.3 Astra session | present, depends on journald rate limiting (A5) |

No verifier raised a new lead that lacks a second family. The new material in the -ver2, HW-AMD1BM-ver and LEFTOVER-XFAM summaries is verdicts, precision notes or clean inventory reads.

Caveat: ENTRY-XEN FINDING-01 (MTRR cache flush, `bug:low`) and LEAD-01 (task-switch loop, `bug:low`) were found by Claude. Their valid rerun is ver2, also Claude. Their other-family evidence is the Gemini first verifier, whose Intel run overlapped another lane's openQA session. Its AMD bare-metal run of both was not affected, and ver2's own model record names that AMD run as "the remaining Gemini evidence". But section 7 and the superseded pointer at the top of `ENTRY-XEN-20261217-ver/SUMMARY.md` say the whole verifier was invalidated. Both items are `bug:low` tracker notes, so no submission depends on this. Next action: one sentence in PLAN.md section 7 saying that the Gemini AMD run is the cross-family check of FINDING-01 and LEAD-01.

## A4. Every confirmed security finding submitted or held with a reason

Result: IN FLIGHT (EXP-U67-01), with two record gaps.

TABLE.md (`R/SUBMISSION-GAP-20261217/TABLE.md`, 66,843 bytes, updated 18 Dec 02:00Z) covers 105 findings: 101 reached, 4 held, 0 open. The seven rows that were behind at 21:54Z are applied. I checked each new submission in the GitHub snapshot (`GITHUB-SNAPSHOT/INDEX.json`, taken 01:29:39Z):

| Item | In the snapshot |
|---|---|
| qubes-issues#11423 `[sec:low]` | Issue, 22:04:55Z |
| qubes-issues#11424 `[sec:mid]` | Issue, 22:20:41Z |
| qubes-zfs#5 `[sec:mid]` | PR, 23:14:02Z |
| qubes-app-linux-split-gpg#125 `[sec:low]` | PR, 22:21:00Z |
| fwupd/fwupd#11617 `[sec:low]` | PR, 22:58:52Z |
| qubes-issues#11422 `[sec:low]` | Issue, 21:11:57Z |

The four held findings:

| Finding | Hold reason | Valid? |
|---|---|---|
| EXP-U67-01 Xen `GNTTABOP_cache_flush` overrun (`sec:mid`) | the Gemini-fallback judge verdict doesn't count; the mail needs a Claude writer | yes. IN FLIGHT: EXP-U67-MAIL-REV-20261217 (Opus 5.5 91 messages, 4 processes on aws2, resume 7 at 02:39Z, the stable-branch citation settled in NOTES.md; `planned/` still empty, no U67 item in `items/`). It will produce the mail text, then a mail judge and the send |
| Forum guides #35168, #3354, #13749 | drafted courtesy notes wait for the user to post them (user decision, 17 Dec; agents have no forum account) | yes |

Nothing waits unjudged: only one queue item has no done, held or parked record (special check 1, last paragraph).

### Special check 1: held security items

`JUDGE-QUEUE/held/` has 240 hold records (237 `.md`, 3 `.json`). I joined each to its item JSON in `items/` (238 found; 2 hold records have no item) and read the title, `title_file`, kind, target, recipients and hold text.

- **27 are security by the brief's definition**: `[sec:...]` in the title or title_file (16), or a mail to a `security@` contact (11). Every one is accounted for in TABLE.md. EXP-U19-ver-01, -02, EXP-U29 and XKe2e2-xen-01 were reached as the patchless XEN-KITS reports of 16 Dec (S36, S37, S40, S38). XKe2e2-xen-02 is S39, which Xen published as XSA-552. EXP-U37-ver is D1, superseded by SG-D1. EXP-U55-ver x2 went out as EXP-U39-08 and -09. EXP-U41 x2 went out as EXP-U41-02. XEN-11325-RFC is S01, held as a duplicate of the 10 Dec mail. The other 18 are body edits, retitles, revisions or keeps of items TABLE.md lists as submitted or fixed (S04, S06, S08, S20, S43, S45, S46, qi-11363, qi-11386, S10/S48, EXP-U28 PRs, EXP-U35-F07, EXP-U38-01, EXP-U45-02). Their hold reasons: superseded by the 16 Dec rework, the user's 15 Dec pause, PR closed by the maintainer, the proof README needing a Claude pass, or the judge's duplicate check.
- **92 more mention `[sec:...]` or "security grounds" only in their notes or planned body.** 91 are accounted for: in the Submitted, Fixed, Open or Not-counted rows, or as duplicates (L1b-i2 is core-agent-linux#714).
- **Not recorded in TABLE.md (1):** `EXP-U10-ver-window-dump-grant-cap-pr` (QubesOS/qubes-gui-daemon). Its planned PR title ends `[sec:mid]`, but its `title` field is empty. Judge JQ19-U10 held it on 12 Dec: the headline maptrack exhaustion wasn't demonstrated, and it is a DoS, which Qubes doesn't treat as security (`held/EXP-U10-ver-window-dump-grant-cap-pr.md`, "Why held", point 2). So it is not a confirmed security finding, and the hold reason is valid, but TABLE.md has no line for it, not even under "Not counted". Next action: add one "Not counted" row (judge JQ19-U10, downgraded to a bug, DoS, headline not shown).
- **Skipped: 121** hold records with no security marking. 29 cite the user's 14 Dec stop on non-security submissions (or marmarek's code-analysis steer). 29 are older RESUBMIT items superseded by the 15/16 Dec rework standard. 33 are other supersedes or duplicates. 30 have other non-security reasons: per-repository spacing, pacing, Proton's sending limit (the xenvif RFC, whose finding S35 was mailed on 10 Dec, and the VT-d kit's 2/2), waiting for a maintainer, or text a Gemini model wrote.

Queue item without a record: `items/HEADS-2280-PTR-20261217.json`, an issue-edit adding a pointer on linuxboot/heads#2280 (a `[sec:high]` issue we already posted). It has a verdict, `hold` (`verdicts/HEADS-2280-PTR-20261217.json`: the body fails style-check on the disclosure and security-grounds lines and needs a Claude writer), but no `held/` or `done/` record, so it sits in `items/`. It is not a missing submission. Next action: write its `held/` record, or queue the Claude rewrite the verdict asks for.

## A5. EXP-U36-01 to -06: independent live verdict with a proof page

Result: MET.

- 06 (c): `proofs/QubesOS__EXP-U36-live-verdict-06c/` is on origin/main (added in fb7159d6f, 17 Dec 23:04Z), with README.md, the raw logs, scripts, `verdict/VERDICT-GPT-06C.md`, `.models`, the GPT input and `gpt-transcript-06C.jsonl`. The `.models` file shows `openai/gpt-6.3-astra`, 2 assistant messages and one read tool call; the transcript names only `gpt-6.3-astra` (8 model fields). Verdict: "PRESENT. The missing lines depend on journald's rate limiting", with control 150/150, paired 0/150 and rate limiting off 150/150. The run was done by EXP-U36-06C-20261217 (Opus 59) on a private overlay of a stock R4.4 disk, with KSM off.
- 01 to 05 and 06 (a), (b), (d), (e): `proofs/QubesOS__EXP-U36-live-verdict/`, as in the 17 Dec audit (GPT 6.3 Astra sessions for environments A and B). Its independence caveat still holds: in run A, GPT's session started a 3-message Opus subagent for an environment fact.
- 03 and 04 have no R4.4 verdict. That isn't needed: every item has a live verdict on at least one release.

## A6. Security-relevant new repositories cloned, and the refresh loop covers them

Result: MET.

- `/srv/qubes-lab/repos` has 263 git clones. `desktop-config-dist` and `icon-pack-dist` (Kicksecure) are among them now. Every 2.1 or 2.2 line that says cloned, or that was a gap, has a clone (0 missing).
- Refresh runs: `R/UPSTREAM-DELTA/20261217T2206Z` (263 ok) and `20261218T0001Z` (262 ok, 1 `fetch_failed`). Every clone's FETCH_HEAD is from 18 Dec 00:01Z, linux-next and the two Kicksecure clones included. The one failure is `grub-upstream`, which got an HTTP 500 from git.savannah.gnu.org at 00:01Z and fetched fine at 22:06Z. It's transient, so no action unless it repeats. If the loop keeps its 6-hour interval, the next run is due about 06:0xZ. I can't see the loop's process on the workstation from aws2; the two runs since the last audit are the evidence.
- `ops/state/aws-repos.txt` lists exactly the 263 clones (0 missing, 0 extra), and ops_sync.py now rewrites it from the clones on every run (its docstring, line 12).

## B1. Every non-secret file in the tracker's ops/, kept current by ops_sync.py

Result: MET for aws2 and the lab host. The workstation's own files can't be read from this lane.

Method: as on 17 Dec, I compared git blob hashes of 279 files with every blob under origin/main `ops/`, `skills/` and `scripts/` (606 blobs). The 261 aws2 files were `/srv/lanes/*.{sh,py,md,json,ts}`, `/srv/lanes/rules/*`, `/srv/lanes/tools/**`, `/root/.omo/omo.jsonc`, `/root/.omo/agent/AGENTS.md`, `/root/.omo/agent/extensions/*`, all of `/root/.omo/agent/skills/` and `/root/setup.sh`. The 18 lab-host files were `/srv/qubes-lab/scripts/*`, the runs-level `*.py` and `*.sh`, and `JUDGE-QUEUE/README.md`. Data: aws2 `/srv/lanes/GOAL-AUDIT-20261218/scratch/b1/`.

| Result | Count | Files |
|---|---:|---|
| Published, byte-identical | 244 | the runners, rules, tools, skills, `omo.jsonc`, extensions, the lab scripts, and now `/root/setup.sh` |
| Differs only by scrub placeholders | 9 | `/srv/lanes/AGENTS.md` and `/root/.omo/agent/AGENTS.md` (published as `ops/agents/workspace-AGENTS.md` and `global-AGENTS.md`; the word diff shows only the instance ID, the third-party server name and the local dispVM name replaced); `/srv/lanes/rules/BRIEF.md` (IP, cost and path placeholders; the published copy has the amd1bm section, 4 mentions); `style_check.py`, `test_style_check.py`, `TEST-OUTPUT.txt`, `clear-human-communication/SKILL.md` (the dispVM name and a sample instance ID replaced); `precision.csv` (not diffed); `publish_proof.py` (IP placeholders) |
| Not published, expected | 26 | `/srv/lanes/tools/vendor/` (22 files: GitHub's markdown CSS, octicons, Noto and Liberation fonts with their licences). REPRODUCE.md tells a rebuilder how to fill `vendor/` before `render_md.py --selftest`. Also the 4 two-line extension loaders omo generates (`diff.js`, `files.js`, `prompt-url-widget.js`, `tps.js`), as on 17 Dec |

The three open items of 17 Dec are closed. The BRIEF.md and AGENTS.md drift is gone, and ops_sync.py's REMOTE list now takes `/srv/lanes/AGENTS.md` from aws2 (published copy, line 305). `/root/setup.sh` is published (listed in its line 311 and in FILES.md line 92). `aws-repos.txt` is regenerated (A6). The latest ops sync commit is 0fefce18e (02:09:26Z).

Notes, not blocking:

- aws2's `/root/.ssh/config` entry `dom0` proxies through `/srv/qubes-lab/vm/mux/proxy.sh` on the lab host, and `/srv/qubes-lab/vm` no longer exists there. So the alias is stale, although lane briefs still list `ssh dom0` as a standing lab. REPRODUCE.md already says the script isn't published and gives `dom0-exec-locked.sh` instead. Next action (outside the goal): drop or repoint the alias, and take `ssh dom0` out of the lane context.
- `/srv/e2e/scripts/dom0-ssh-proxy.sh` runs on e2e1, aws3 and aws4, outside the three machines B1 names. REPRODUCE.md calls those hosts optional for a rebuild and says the script isn't published.
- Not checked: the workstation's own files (FILES.md names it as the source of most of ops/), its monitors and its ledger.

## B2. ops/REPRODUCE.md, written by a Claude writer

Result: MET.

- `ops/REPRODUCE.md` on origin/main has 408 lines and 32,316 bytes, last changed in 6bfea9ea9 (01:25:56Z, 363 lines changed).
- Its sha256 begins `00c61324`, the same as the round-2 candidate that Gemini's re-review accepted. Source: `ops/memory/notes/facts/2026-12.md` line 1263: "REPRODUCE.md round 2 ... was accepted by Gemini's re-review ... sha256 00c613242602a42e..."
- Writer record: line 1262 of the same file says the guide "was written by Claude Opus 5.5 on 2026-12-17 from the files in ops/ and revised on 2026-12-18 after Gemini 4 Neon reviewed it". Line 1251 records the Gemini review at ad086bfd (12 requested changes, 0 scanner hits). The guide's last line says the same: "Written with AI assistance: Claude Opus 5.5 wrote this guide on 17 Dec 2026 from the files in ops/ and revised it on 18 Dec after Gemini 4 Neon reviewed it against them."
- Limit: both records are the orchestrator's own notes ("The assistant reported ..."). No lane transcript on aws2 wrote the guide, so I couldn't confirm the writer's model from a transcript.
- The review's points that I checked are in the guide or its templates: the `.extra-scrub-ips` and `ip-A-B-C-D` requirement (lines 239 to 242); `models.json` (line 207); the writer-agent folders (line 274); the unpublished mux proxy (line 182); the clone list now complete (line 231, B1); `ovh_firewalls` and `aws_creds_file` in `ops/templates/home/sec/ledger/egress.conf.example`.
- Not a B2 blocker: style-check can't pass an ops/ document. It leaves 138 internal-vocabulary FAILs, which the memory note (public-ops-publishing.md) leaves to the user.

## B3. A scan of the pushed tree on origin/main

Result: OPEN.

I ran `ops/tools/public_scan.py` (the copy at origin/main) over each of the 20 top-level entries at f852cad9f (02:24:19Z). Results: `R/GOAL-AUDIT-20261218/scratch/b3/` (kind and file:line only). Every entry finished with rc 0 or 1, except `evidence/`, which has rc 2 because it holds no text file (only LFS binaries).

| Kind | Hits | Where | Reading |
|---|---:|---|---|
| e-mail address | 6,191 | proofs 5,247, verification 467, patches 191, reproducers 114, docs 87, advisories 62, traces 20, scripts 2, README 1 | 268 domains. The top ones are upstream lists and authors' employers (linux.it, lists.linux.dev, debian.org, fedoraproject.org, gentoo.org, suse.com, redhat.com, citrix.com, kernel.org), plus false positives (`glibc_2.2.5`, systemd unit names, `pytest.mark`, `127.0.0.1`). All 93 `proton.me` hits are our public sender address or Message-IDs (432 and 143 matches, 0 other local parts). The 28 `ec2.internal` hits are `<email>` with the host part already scrubbed |
| public IPv4 | 3,517 | proofs 3,372, verification 35, reproducers 37, traces 33, patches 13, docs 10, advisories 7, work 8, audit 2 | third-party addresses in traces and proofs, except the 8 work/ hits below |
| public IPv6 | 86 | proofs 61, reproducers 10, verification 8, patches 6, audit 1 | third-party |
| too large to scan | 2 | `proofs/QubesOS__qubes-builder-gentoo__15/e2e-prepare-chroot-base.log`, `proofs/xen__xenstored__release-stubdom-uaf/raw/stock-asan-stubdom/xenstored-trace.log` | not read |
| tokens, keys, instance or account IDs, internal host names, OVH server names, cost figures | 0 | anywhere | |

Our own addresses: I compared them with the whole tree. Plain, dashed (`ip-A-B-C-D`) and regex-escaped forms were tried; no value was printed. The sources were the lab host's interfaces and host name, the 5 lines of `.extra-scrub-ips`, aws2's interfaces and the 8 address-shaped HostName lines of aws2's ssh config. The lab host has no HostName lines. The workstation's ssh config and the egress state live only on the workstation, which this lane can't reach, so they weren't compared.

| Source | Plain | Dashed | Escaped |
|---|---:|---:|---:|
| lab host interfaces and host name | 0 | 1 | covered by the escaped search |
| `.extra-scrub-ips` | 0 | 0 | covered |
| aws2 HostName addresses | 0 | 0 | covered |
| aws2 interfaces | 19, all the podman default bridge address, which proof scripts use for their own test bridge: not identifying | 0 | covered |
| all of the above, escaped form | | | 4 lines, below |

Open items:

1. **Four of our lab-host addresses are on origin/main.** They sit in `work/ops-stage/ops/tools/publish_proof.py:27-28` and `work/ops-stage/ops/hosts/aws/srv/qubes-lab/runs/completion-20261212/publish_proof.py:26-27`, written as regex-escaped literals in the scrub rule labelled `<lab-host-ip>`. These are the scanner's 8 `public-ipv4` hits under `work/`, the same as in B3-FULLSCAN-20261218 at 00:34Z. At least one of them is in our current lists (escaped search), and the published `ops/tools/publish_proof.py` has all four as `<host-ip>`. They are still there at ae6c33ef1 (02:34:49Z), after the work_sync push. `work/ops-stage/` is a staged copy of the ops/ export from before the scrub. ops_sync.py says work_sync leaves out folders that hold the export manifest (line 44), but this folder got through. Next action: remove `work/ops-stage/` from the work/ mirror (or make work_sync apply ops_sync's scrub to escaped-dot addresses), push, and make the gate block `work/` public-ipv4 hits that match our own lists. Under the standing rule, published history isn't rewritten, so the addresses stay in old commits; whether that needs anything more is the user's call.
2. **The lab host's EC2 host name is on origin/main** at `work/R44-LAB-EXP-U36-20261217/lane-tools/redact_stage.py:8`, inside a redaction regex (`\bip-A-B-C-D\b`). The scanner's `aws-internal-hostname` rule misses it because the `b` of the regex's `\b` defeats its `(?<![a-z0-9])` lookbehind. Next action: scrub that line (and the lane-tools copy, if work_sync mirrors it again), and extend the rule to accept a preceding backslash escape, as the IPv4 rule already does.

GRUB maintainer mail material in work/ (checked at ae6c33ef1, 02:34:49Z, after the work_sync run): `COUNCIL/MAIL-GILBERT-GRUB*`, `JUDGE-QUEUE/*/MAIL-GILBERT-GRUB-LEO*`, `MAIL-LEO-GRUB-2*` and `GRUB-KIND-REJUDGE/VERDICT.md` are gone. A path search for GILBERT, MAIL-LEO-GRUB and GRUB-KIND-REJUDGE finds only `work/GRUB-KIND-REJUDGE/STATUS` and `SUMMARY.md`, so no re-check 20 minutes later was needed. SUMMARY.md (3,300 bytes, no e-mail address, no Message-ID) still has one bullet that paraphrases what the maintainer's message asked for: our private-report process and a merge request. Next action: the orchestrator decides whether that message was private mail. If it was, the bullet goes in the next work_sync.

Hosting account handle and order number in work/ops-stage/: none. Searches for OVH-style handles, "nic handle", "order no/number/#/id", `orderId`, "account handle/number/id" and order or invoice words next to a 6+ digit number found 0 lines in `work/ops-stage/` (475 files). Under `ops/` they found scrubbed placeholders (`<order-id>`, `<account>`), queue item IDs, and the made-up fixtures of `ops/tools/test_ops_sync.py`, whose order value is a synthetic digit sequence.

Private observations about people: the scanner doesn't look for these. I checked only the GRUB files named in the brief.

## In flight at 02:40 UTC

| Lane | State (aws2 processes, last transcript write) | What it will produce |
|---|---|---|
| EXP-U67-MAIL-REV-20261217 | alive: 4 processes, resume 7 at 02:39Z, Opus 91 messages | the EXP-U67-01 report for security@xenproject.org; then a mail judge and the send; then a TABLE.md row |
| RESUBMIT-V3-core-admin-3 | alive: 12 processes, write at 02:24Z, Opus 921 + 150 over ai-gateway-anthropic | the QubesOS/qubes-core-admin#1042 revision (`PR-1042/`: bundle, body, shape and style records) |
| FINDINGS-UPSTREAM-STATUS-20261218 | alive: 4 processes, write at 02:25Z, Opus 65, base ba67de83e | the refreshed upstream-status findings page |
| DOCS-PROOFS-01-A2 | alive: 6 processes, write at 02:25Z, Opus 198 | docs patch for the first group of proof READMEs |
| DOCS-PAGES-A2, DOCS-PROOFS-02-A2 | done (02:15Z, exit 0) | their `docs.patch`; DOCS-PROOFS-02-A2 has a PUBLISHED.md |

The workstation's `ledger/docs.queue` can't be read from aws2, so other `*-A2` successors there aren't listed.

## Next actions, in order

1. B3: remove our four lab-host addresses from `work/ops-stage/` (drop the folder from the work/ mirror, or scrub escaped-dot addresses), and push.
2. B3: scrub the lab host's EC2 host name from `work/R44-LAB-EXP-U36-20261217/lane-tools/redact_stage.py:8`.
3. B3: make `public_scan.py`'s internal-hostname rule match after a regex escape, and make the push gate block `work/` address hits that match our own lists.
4. B3: the orchestrator decides whether the bullet about the GRUB maintainer's message in `work/GRUB-KIND-REJUDGE/SUMMARY.md` repeats private mail, and drops it if so.
5. A4: let EXP-U67-MAIL-REV-20261217 finish; run a Claude mail judge; send the EXP-U67-01 report; move its TABLE.md row to Submitted.
6. A4: add a "Not counted" row to TABLE.md for EXP-U10-ver-window-dump-grant-cap (JQ19-U10: DoS, headline not shown).
7. A4: write a `held/` record for `HEADS-2280-PTR-20261217` (verdict hold), or queue the Claude rewrite its verdict asks for.
8. A3: one sentence in PLAN.md section 7 naming the Gemini first verifier's AMD run as the cross-family check of ENTRY-XEN FINDING-01 and LEAD-01; optionally delete the two stale sentences there (A1).
9. In flight: let RESUBMIT-V3-core-admin-3, FINDINGS-UPSTREAM-STATUS-20261218 and DOCS-PROOFS-01-A2 finish.
10. Outside the goal: drop or repoint aws2's stale `dom0` ssh alias, and take `ssh dom0` out of the lane context.

## Method and limits

- Hosts: aws2 (`qubes-lab-aws2`, boot_id e8ad5338-df7d-4ce8-b79d-67546ebeb636) and aws (lab host). The workstation wasn't reachable from this lane (no ssh alias on aws2), so its files, monitors, ledger, ssh config and egress state weren't checked.
- Verdicts come from the lanes' SUMMARY.md, STATUS and queue records; none was re-run. Transcript counts are my own.
- GitHub: 5 anonymous API calls (QubesOS pages 1 to 3, Whonix, Kicksecure). Our own items came from the snapshot.
- Private values: our own addresses and HostName values were compared from mode-600 files in `/tmp` on aws2 and the lab host, deleted afterwards, and never written to this folder. One slip: a cell that printed lines 24 to 29 of the `work/ops-stage` copies of `publish_proof.py` showed the four escaped lab-host addresses in this lane's own transcript (aws2 `/srv/lanes/GOAL-AUDIT-20261218/out.jsonl`), because my mask didn't cover escaped dots. They are in no file I wrote. That transcript should be treated like the others that hold private values: encrypted backups only, not published.
- This is an internal lane record, so style-check wasn't run on it.

## Model record

| Step | Model (this lane's transcript) |
|---|---|
| Reading the records, the transcript counts, the queue cross-check, the B1 hash comparison, the scans and own-address checks, and this file | Claude Opus 5.5 (`anthropic/claude-opus-5-5`), 84 finished assistant messages at 02:40Z, no errors; no refusal fallback answered |
