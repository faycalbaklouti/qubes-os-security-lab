# FINDINGS-EXP-U66: the EXP-U66 audit (qubes-bsd-guests tester drop 2 live, and the drop 1 paths left untested) in the tracker

Deliverable: `docs.patch` in this folder, a `git diff` of the tracker clone at the base in `BASE.txt` (`7e36b1be`), with the new files added through `git add -N`. It adds 43 files and changes 7, listed in `FILES.txt`. `git apply --cached --check` passes on the base and on the tracker's `main` at `5661a1b9` (16 Dec, after about 20 newer commits, none of which touch these files). Every page was written by Claude Opus 5.5: the writer gate found Fable 5.2 unavailable at lane start (`family.note`).

## Where each finding went

Where the second run (EXP-U66-ver) corrected the first (EXP-U66), the second run's verdict is used and the notes page says so.

| Finding | Verdict | Tag | Page | Sources |
|---|---|---|---|---|
| U66-01, security part: qubes made from drop 1 or drop 2 run without OpenBSD's base errata until the template is updated, and nothing prompts that update | confirmed live by both runs; framed as the maintainer documents it (a new template is updated after install, errata come through `syspatch`) | `sec:mid` | existing advisory `advisories/04-community-projects/01-MEDIUM-qubes-bsd-guests-openbsd-drop1-base-errata.md`, updated in place: framing, drop 2 live results, the 17 versus 35 pointer, the code-read caveat for the update tools, issue link, fix state, limits. Its proof folder `proofs/Nio692001__qubes-bsd-guests__openbsd-base-errata/` (already published, linked from the issue) is reused unchanged. | EXP-U66-ver `logs/S1-static-drop2.log`, `logs/raw/L2-template-checks.log`; EXP-U66 `logs/raw/B1-template-drop2.log` |
| U66-01, update check | confirmed by both runs | `bug:mid`, covered by the same report | `proofs/...openbsd-drop1-update-check/README.md`, drop 2 section rewritten | EXP-U66-ver `L2`; EXP-U66 `B1`, `B2` |
| U66-02: SSH daemon and user listeners reachable from the net qube; app qubes share the template's host key | confirmed, exposure only, no login tried | `bug:mid` | `proofs/...openbsd-drop1-inbound-ssh/README.md`, drop 2 section rewritten; new `logs/drop2-app-qube-checks.log` and its script | EXP-U66-ver `L3`, `L2`; EXP-U66 `B2`, `C-live-full`, `C3`, `02-inspect` |
| U66-03: updates proxy of an OpenBSD net qube forwards a bare LF and splits its log line, doesn't deny IPv4-mapped addresses, reads an unbounded body, runs as root | mechanism confirmed, scope narrowed: no "request smuggling" (the template injects into its own request); the mapped bypass needs IPv4 mapping (none on OpenBSD, off by default on FreeBSD); the role is outside drop 2 | `bug:low` | new `proofs/Nio692001__qubes-bsd-guests__openbsd-drop2-updates-proxy/` | EXP-U66-ver `L4-netvm-proxy.log`, `H1-proxy-harness-netns.log`; EXP-U66 `D2-openbsd-netvm.log`; source at `7824c4da` |
| U66-04: `qvm-open-in-vm` with a URL fails as root | confirmed by both runs | `bug:low` | new `proofs/Nio692001__qubes-bsd-guests__openbsd-drop2-open-url-as-root/` (README only, it links the two logs) | EXP-U66-ver `L3`; EXP-U66 `C-live-full`; source at `7824c4da` |
| U66-05: `qvhci(4)` reply against timeout double completion | unchanged in the source and in the two re-disassembled functions of the drop 2 kernel; not reproduced | `bug:low` | `proofs/...openbsd-drop1-usb-double-completion/README.md`, drop 2 section rewritten; new `logs/drop2-usb-driver.log` | EXP-U66-ver `S1` |
| U66-06, install: on a slow host the install exits 0 without `qrexec`; in the second run the template never came up again until a `--skip-start` reinstall | confirmed by both runs; the worse effect was found by the second run | `bug:low` | `proofs/...openbsd-drop1-install-timeout/README.md`, drop 2 section rewritten; six new logs, three scripts | EXP-U66-ver `L1`, journal, `L2a`, `L2b`, `qvm-start-debug`, `L2x`, `L1b`; EXP-U66 `A-install-drop2-v2` |
| U66-06, packaging: repository file `enabled=1`; drop 1 lab kernel in the new `/bsd.xen.prev` fallback slot; RPM description names GUI agent 0.1.0.11; `/etc/qubes-root-trim` never made (no reader); audio agent as root; tester guide icon note | confirmed | `bug:low` | `proofs/...openbsd-drop1-image-hygiene/README.md`, drop 2 section rewritten; new `logs/drop2-kernels-in-image.log`. The repository file stays on `...openbsd-drop1-repo-key-scope`, unchanged, which already says `enabled=1` at drop 2. | EXP-U66-ver `S1`, `L2`, `L3`; EXP-U66 `02-inspect`, `C-live-full` |
| Covered clean: signatures, dom0 refusal without the key, dom0 key ring and repositories unchanged, no scriptlets, image parity, template proxy, `doas` rules, `qvm-copy` as user, absent services, no xterm, `qubes-fstrim`, the project's fixes 1 (partly) and 2, clipboard both ways, audio playback and capture, USB attach, read and detach | held, with three first-run claims narrowed | - | new `proofs/Nio692001__qubes-bsd-guests__openbsd-drop2-live-checks/` with the first run's live logs and scripts | EXP-U66 `A-install-drop2-v2`, `B1`, `B2`, `C-live-full`, `C2`, `C3`, `C5`, `02-inspect`, `check_bsd_xen_disas.txt`; EXP-U66-ver `S1` |

The audit notes page `docs/audits/exp-u66-2026-12-15.md` has every finding with verdict, tag, destination and record, why only one is a security issue, the second run's corrections, three narrowed first-run claims, the checks that held, what was not covered (FreeBSD, OPNsense and Redox have no release; drop 1 itself wasn't rerun), versions, test levels with KSM and the timing note, and the report to the project. The drop 1 notes `docs/audits/openbsd-drop1-2026-12-14.md` got a pointer to the drop 2 notes and the report sentence ("findings 3 to 8 here only", findings 1 and 2 in the public issue).

Release inventory: the repository had only the tags `openbsd-drop1` and `openbsd-drop2`, and `main` was at `7824c4da` on 16 Dec (`git ls-remote`). No FreeBSD, OPNsense or Redox release existed to audit.

## Security finding: hold condition and framing

The brief holds the proof page until the maintainer-requested issue is posted. It is posted: `docs/submissions.md` lists [Nio692001/qubes-bsd-guests#1](https://github.com/Nio692001/qubes-bsd-guests/issues/1) (`sec:mid`, opened 2026-12-15 22:27 UTC), and `GITHUB-SNAPSHOT/Nio692001__qubes-bsd-guests__1.json` (taken 2026-12-16 04:07:35 UTC) shows it open, with no comments. Its proof page is the existing, already published `openbsd-base-errata` folder, and the advisory and both notes pages link the issue.

No second advisory was made: `01-MEDIUM-...-openbsd-drop1-base-errata.md` already covers drops 1 and 2, so a new number would duplicate it. The page keeps its file name (no renames). Its title and lead now follow the maintainer's framing: the template is meant to be updated after install like any new template, its tester guide says errata come through `syspatch`, and with dom0's defaults the update check doesn't start, so dom0 never records pending updates. The update tools are marked as read in the dom0 code, not seen on screen.

## Duplicate check

Our own issue #1 covers the security finding, so nothing was queued. The six non-security findings stay tracker-only (non-security submissions are stopped, 14 Dec). This lane wrote no JUDGE-QUEUE item.

## Corrections made in the pages

Second run over first run: the static helpers carry only the resolver bound in the logs (the zlib and xlibs claims were dropped, and the drop 1 zlib comparison carries over for the unchanged image converter); "request smuggling" became header injection into the caller's own request; FreeBSD's mapping is off by default; the shared host key comes from the second run's comparison; the install's worse effect; `/bsd.xen.prev` is now a documented slot; the root-trim flag has no reader.

Narrowed against the first run's own logs: "all 54 agent files match" is 53 identical plus one empty file not recovered; "no dom0 audio leak" rests only on an all-zero recording without a microphone; "fix 1 retries 11 times then panics" has no log, only the `xen_bus_dmamap_tryunload` call in `xbf_stop` was checked. An earlier draft also listed the `qubes.GetDate` call under the narrowed claims; that misattributed a claim the first run never made (its summary listed only the five refused checks), so the bullet was removed in council round 2. The live-checks page explains that this call runs by design. The first run's `01-verify-drop2.log` is not published: its repodata lines say `match=False` because its script compared the compressed files with the wrong checksum, and `02-inspect-drop2.log` repeats the check correctly.

## Scrubbing of published logs and scripts

Qube names became role names (`obsd-app`, `obsd-net`, `test-net`, `linux-app`, `proxy-observer`, and `other-qube` for another lane's qube in one `xl list`). The run markers `EXP-U66` and `EXP-U66-ver` became `TEST-01` and `TEST-02` (same length). The policy file became `29-test.policy`, lane paths `./` and `./work/`, and `qubes-lab-aws2` became `analysis-host`. Boot IDs were removed, guest script names and step markers renamed, one script comment naming the lab host rewritten, and two "lane" phrases in script strings replaced. A scan of every added line found no public IP address, instance ID, lab host name, lane name, session path or token. The lock path `/root/e2e/LOCK` stays in two scripts, as in earlier published proofs. Not published: the cleanup logs and `SWAP-entries.log` (they list other lanes' work and lab policy names) and the failed tries `C4`, `L4a`, `L1a` and the first `A-install` and `B` attempts. The pages say so where it matters.

## Checks

- `render_md.py --check`: 0 errors on all eleven pages, so every link and anchor resolves and every image has alt text. WARNs: unbreakable runs and long rows in table cells (mostly links), on the notes of drop 1 (3, already there before this change), the advisory (1), the updates proxy (1), the live checks (4) and the USB page (1). The results tables of the live-checks page and the notes scroll sideways on a 390 px phone, as wide GitHub tables do. Screenshots checked: the notes (desktop light, phone light), the advisory (desktop dark) and the live-checks table (phone light).
- `style-check --kind issue`: 0 FAIL on all eleven pages. The one WARN left on seven pages is S6 on the `Models used` line, a single-sentence model list that the tracker uses on every page; the same WARN was on these pages at the base. The first pass had one FAIL (KSM without a timing statement on the SSH page) and 27 WARNs. The FAIL and 20 WARNs were fixed before the council, and the other 7 are this model-line WARN.
- Council: `/srv/lanes/council/FINDINGS-EXP-U66/`, copied to `COUNCIL/FINDINGS-EXP-U66/` on the lab host. Plan in `PLAN.md`, fact sheet in `FACTS.md`. Round 1, prose: RESULT clean, 45 cuts, reader restated the lead. Round 2, prose, on the revised pages: RESULT clean, 31 cuts, reader restated the lead. Both rounds' `RESPONSES.md` answer every cut and every reader point. Rejected cuts: the maintainer's framing sentence (twice, required by the brief), the URL page lead (twice, it puts code in the first sentence), and nine cuts that hit older text from other lanes. Accepted cuts were applied to all occurrences. After round 2, three claims were narrowed to the logs (the `doas` bullet removed, "install changed nothing in dom0", "race unchanged"), the model lines gained the text review, and six changed pages gained the "Written with AI assistance." trailer.

## Models per step

| Step | Model |
|---|---|
| finding, static review, first live run (EXP-U66) | Gemini 4 Neon (`ai-gateway/gemini/gemini-4-neon` xhigh), 100% of turns per its SUMMARY.md |
| verification, second live run, Linux harness (EXP-U66-ver) | Claude Opus 5.5 (`anthropic/claude-opus-5-5`), 162 of 162 assistant turns per its SUMMARY.md |
| all page text and edits, log scrubbing, claim checks against the raw logs (this lane) | Claude Opus 5.5 (`anthropic/claude-opus-5-5`): all 143 assistant messages in `out.jsonl`, no refusal or fallback |
| council cut and reader passes, rounds 1 and 2 | GPT 6.3 Astra (`openai/gpt-6.3-astra`); `council.py` accepts a critique only when the answering model matches |

## Follow-ups for other lanes

- Index pages were not touched, as the brief says. `advisories/04-community-projects/README.md` lists only the qubes-mcp pages and doesn't link the bsd-guests advisory. The new notes page and the three new proof folders need links from the indexes.
- The local tracker clone and scratch copies were deleted at the end.
