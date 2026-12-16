# FINDINGS-EXP-U52-A2: tracker pages for the EXP-U52 audit of five community tools

This lane continues FINDINGS-EXP-U52, which was stranded on lanes4. That lane's dir held only STATUS, but it had drafted pages and run council rounds 1 to 3 under `COUNCIL/FINDINGS-EXP-U52` (round 3 blocking, no responses). This lane found those records after its own first draft, read the critiques and fixed every point that applied (listed in round-1 RESPONSES.md). It wrote two advisories for the one security finding, split in two by the cross-family review, one audit notes page for everything else, and five new proof folders. The main proof folder of the security finding is COMMUNITY-SEC-DRAFT's, reused unchanged. Nothing was posted, pushed, mailed or queued; no subagent was started.

## Deliverable

| File | What it is |
|---|---|
| `docs.patch` | 25 new files, 4165 added lines, no change to existing files; sha256 `866173ac0353a7a2f6d822285dae857fd5fe384a8c8585858e4d128dc1757337`. Applies cleanly (`git apply --cached --check`) to `BASE.txt` and to the tracker head `0be97d9ae` (11:34 UTC). It is byte for byte the artifact of council round 3. |
| `FILES.txt` | the 25 paths |
| `BASE.txt` | `c147de7086514044a8a4339b7783b01b74011af7` |
| `proof-for-publish/slchris__qubes-air__direct-transport-calls/` | byte-identical copy of `COMMUNITY-SEC-DRAFT/proof-for-publish/slchris__qubes-air__direct-transport-calls/` (24 files). Both advisories and the notes page link it. `docs_publish.py` publishes it before docs.patch, or skips it when it is already published under that name. This lane changed nothing in it. |
| `PLAN.md`, `NOTES.md` | decisions and the lane log (skills loaded, fact checks, fresh checks, model check, late find of the moved lane's council) |

New pages, all written by this lane:

- `advisories/04-community-projects/06-MEDIUM-qubes-salt-config-grpc-direct-calls.md`
- `advisories/04-community-projects/07-LOW-qubes-air-ssh-direct-calls.md`
- `docs/audits/exp-u52-2026-12-14.md`
- `proofs/PentHertz__RF-Swift__qubes-install-and-container-defaults/README.md` (+3 logs)
- `proofs/deeplow__qubes-terraform-poc__readme-policies-and-rule-rendering/README.md` (+2 logs)
- `proofs/unman__qubes-task__dom0-repo-and-cli-crash/README.md` (+2 logs, the HTTP check of 16 Dec with its script, the stock repo-file excerpt)
- `proofs/forum__19071__kali-template-upgrade-and-sshd/README.md` (+1 log, 4 inventories)
- `proofs/slchris__qubes-air__admin-api-policy-evaluation/README.md` (+ `summarize.py`, `summary.txt`)

No index page was edited (README.md, advisories/README.md, advisories/04-community-projects/README.md, proofs/README.md); the documentation lanes add the links. Advisory numbers 06 and 07 were the next free ones at the base and still are at the current head.

## Findings, verdicts and pages

Where the verifier or the review corrected the finder, their verdict is used and the notes page says so ("Claims that were corrected").

| Finding | Verdict | Page | Source files |
|---|---|---|---|
| 01a qubes-salt-config: direct `qubesair.GrpcProxy` calls skip the RemoteVM prompt and grants | confirmed, `sec:mid` | Advisory 06; proof: COMMUNITY-SEC-DRAFT folder | EXP-U52-ver `logs/air-real-v023-3arm-bm.log`; XFAM `VERDICTS.md` 01a; COMMUNITY-SEC-DRAFT `grpc.md`, `traces/`, `checks/` |
| 01b qubes-air: direct `qubesair.SSHProxy` calls (line 68) | confirmed, `sec:low` (finder and verifier: mid; the review lowered it) | Advisory 07; same proof folder | same, `ssh.md`; XFAM 01b |
| 01c direct calls run UnlockData/RekeyData on the remote | refuted (the released agent refuses both; the finder used a mock `relay-call`) | notes page | EXP-U52-ver log B5a/B5b; `grpc.md` |
| 01d SSHProxy script input checks | downgraded, `bug:low` hardening | notes page | XFAM 01d |
| 01e ConnectTCP for every caller | refuted, documented design | notes page | XFAM 01e; `server.go` L889-905 at `0fc61e9` (read by this lane) |
| 02 RF Swift template install, unsigned RPM, default container settings | confirmed, `bug:low` (run with a stand-in Alpine image) | notes page; RF Swift proof | EXP-U52 `finding-02/poc/rfswift-{live,part2,part3}.log`; XFAM 02; guide re-read 16 Dec; `get_rfswift.sh` L2114-2131, L2290-2299 |
| 03 qubes-terraform-poc README policies, rule newline, undocumented reach, `--nogpgcheck` | confirmed, `bug:low` | notes page; terraform-poc proof | EXP-U52 `finding-03/poc/tf-live-bm{,3}.log`; XFAM 03; `policy.py` L46-61, `qubes_adapter.py` L403-409 |
| 03b management qube can tag a created qube `backup-restore-mgmt` | duplicate of QubesOS/qubes-core-admin#1032 (our `sec:low` PR, open) | notes page and terraform-poc proof | `tf-live-bm3.log`; JUDGE-QUEUE `done/EXP-U23-ver-04-backup-restore-tags.md` |
| 04 qubes-task repository without `includepkgs`, unsigned metadata, CLI/GUI crashes | confirmed, `bug:low` | notes page; qubes-task proof | EXP-U52 `finding-04/poc/{qubes-task-live.log,3isec-rpms-audit.txt}`; XFAM 04 and its repo-file evidence; HTTP check 16 Dec; `qubes-task` L21, L40, `qubes-task-gui` L38 |
| 04b older `3isec-qubes-git` and `-mullvad-vpn` builds | possible overlap with unman/shaker#36 and Advisory 56 (file names match, contents not compared) | notes page, qubes-task proof | XFAM 04b; `3isec-rpms-audit.txt` file lists |
| 05a Kali guide key fails and goes to `trusted.gpg.d` | confirmed, `bug:low`; already published as `proofs/forum__19071__kali-archive-key/`, linked; confirmed here in a template | notes page | `kali-live.log` L59-76 |
| 05b Kali full upgrade removes Qubes packages, sshd on all addresses, firewall flush in post 8 | confirmed, `bug:low` | notes page; Kali proof | `kali-live.log` L84-122, L312-365; inventories; topic 19071 re-read 16 Dec |
| 05c guide for unman's Kali template (topic 43654) imports his key into dom0's RPM database | `bug:low`, read from the guide | notes page | the guide at `Fatima-yo/Fatima-how-to-book` `0291aa4` (read 16 Dec); `qvm_template.py` `verify_rpm` L781-812 at upstream `e0746d6` |

The clean checks on the notes page separate live checks, checks this lane re-read at the cited commit, and items only the first pass read.

## Duplicates and submission state

- This lane queued nothing, and nothing here could become a PR, issue, comment or mail. FINDINGS-EXP-U52 queued nothing either (JUDGE-QUEUE items, claimed, done and held checked).
- The two slchris issues are queued by COMMUNITY-SEC-DRAFT (`JUDGE-QUEUE/items/EXP-U52-ver-*`) and were not posted as of the GitHub snapshot of 16 Dec 10:33 UTC and `docs/submissions.md` of 08:59 UTC. The anonymous issue lists of both repositories on 16 Dec had no report of this: all 95 items of qubes-salt-config and the newest 100 of qubes-air. The second page of qubes-air hit the API rate limit; XFAM's keyword search of 14 Dec covers the older items. When JQ-COMMUNITY-SEC posts the issues, the "Fix state" paragraphs of Advisories 06 and 07 and the lead of the notes page need the issue links.
- No second proof folder was made for the security finding.

## Fresh checks made by this lane on 16 December 2026

RF Swift guide and security page; Qubes R4.3 `templates-community` listing (14 files, no Kali); forum topics 19071 and 43654 and the guide that 43654 links; `qubes.3isec.org` `repomd.xml.asc` (404 for dom0 and templates) and its package listing (older builds kept); `git ls-remote` heads of all seven repositories (qubes-salt-config moved to `69a2063`, cited files unchanged since `08470ce`); `SECURITY.md` in three paths of both slchris repositories (none); the state of QubesOS/qubes-core-admin#1032 (open); the source lines linked on the pages; the relay rules of `30-qubes-air.policy`; the `work` copy of the first pass's policy matrix (byte-identical to the lab copy, and `summarize.py` on it prints `summary.txt` exactly).

## Scrubbing and edits of the evidence

Host names replaced with `<test-host>` and `<bare-metal-host>`, work paths with `<workdir>`, per-run qube names (`e2e-u52-*`, `u52test`) with role names, and two internal audit IDs in log labels with plain words. In RF Swift log 2, one NUL byte became a line break and two escape bytes became `^[`. Every other byte is unchanged, and each README says so. Boot IDs are kept, as in `proofs/alex-schose__qubes-mcp__audit-runs`. The raw policy matrix is not copied (it lists other lanes' qubes on a shared machine), only a derived summary. The first pass's patches are not published (Gemini-written, wider than the bugs, never reviewed); the notes page says that its records keep them and that they are not the tested fix.

## Checks

- `render_md.py --check` on all 8 pages (with the shared proof folder in place): 0 errors. The remaining WARNs are long link texts in "Files" tables and one link in a setup table. The phone screenshots show them wrapping at hyphens, without sideways scroll. Desktop and phone, light and dark, were looked at for both advisories, the notes page and the RF Swift README. The notes page lists the audited tools instead of a wide table, so it no longer scrolls sideways on phones.
- `style-check --kind issue --repo faycalbaklouti/qubes-os-security-lab`: 0 failures on all 8 pages. The remaining WARNs, each answered:
  - S6 long sentence on the `Models used:` line of 06, 07 and the notes page: the line is the tracker's one-line model list, one entry per step.
  - W11 identifier density on the "Names and edits" sentences of four proof READMEs: the sentence maps placeholders to their meaning, so the identifiers are its content.
  - `lead` on the qubes-task README: the code it names is the project's own name, `qubes-task`, which the reader needs first.
- Council (`python3 /srv/lanes/council.py --item FINDINGS-EXP-U52-A2 --kind prose --author anthropic/claude-opus-5-5`, critics of other families):

| Round | Critics | Result | Responses |
|---|---|---|---|
| 1 | cut and reader: Gemini 4 Neon | clean, 0 open reader points, 18 cuts | `round-1/RESPONSES.md`: 16 cuts accepted, 1 accepted in part, 1 rejected with its reason; reader points answered; the moved lane's critic points applied |
| 2 | cut and reader: GPT 6.3 Astra | clean, 0 open reader points, 31 cuts | `round-2/RESPONSES.md`: 19 cuts accepted (some reworded), 12 rejected with reasons; one reader point was a real error (what the management qube sees), fixed |
| 3 | cut and reader: GPT 6.3 Astra | clean, 0 open reader points, 45 cuts | `round-3/RESPONSES.md`: all 45 cuts rejected, because this is the last round and the patch ships as reviewed (none corrects a fact, several would drop a qualification); the three reader questions answered |

Records: `/srv/lanes/council/FINDINGS-EXP-U52-A2/round-{1,2,3}/` on aws2 and `COUNCIL/FINDINGS-EXP-U52-A2/round-{1,2,3}/` on aws.

## Models per step

| Step | Model | Source |
|---|---|---|
| EXP-U52: audit, live runs, reports, test patches | Google Gemini 4 Neon (refusal fallback, 480 of 480 assistant messages) | EXP-U52 SUMMARY.md; XFAM `evidence/model-mix.txt` |
| EXP-U52-ver: intake reads and clones | Anthropic Claude Fable 5.2 | XFAM model-mix |
| EXP-U52-ver: verification, bare-metal run with the released binaries, verdicts | Google Gemini 4 Neon (refusal fallback) | XFAM model-mix |
| EXP-U52-XFAM: cross-family review, verdicts | Anthropic Claude Opus 5.5 | XFAM SUMMARY.md |
| COMMUNITY-SEC-DRAFT: parser runs and checks; pages of the slchris proof folder | Claude Fable 5.2; pages by Claude Fable 5.2 and Claude Opus 5.5 | that folder's README model line |
| FINDINGS-EXP-U52 (moved lane): earlier drafts and council rounds 1-3, read only | Claude Opus 5.5 (author); critics GPT 6.3 Astra and Gemini 4 Neon | `COUNCIL/FINDINGS-EXP-U52/round-*/SUMMARY.md` |
| This lane: fact checks against the raw logs, fresh checks of 16 Dec, scrubbing, the summary script, every page in docs.patch, the council responses | Anthropic Claude Opus 5.5 (every assistant message of the session; the 3 Claude Fable 5.1 attempts at the start returned `400 Operation not allowed` with no content) | this lane's session transcript |
| Council critics of this lane | round 1 Gemini 4 Neon, rounds 2 and 3 GPT 6.3 Astra | council round records |

The model lines on the pages name the steps above; this lane's text is credited to Claude Opus 5.5.

## Follow-ups for the orchestrator

- The tracker's public `work/` mirror holds the first pass's raw files, among them `work/EXP-U52/finding-01/poc/policy-matrix-results.json`, which names other lanes' qubes on the shared machine (`e2e-k1b-gh`, `j2-pdf`, `l1b-cl` and others), and the Gemini-written patches. The pages don't link them, but they are public. Whether the mirror should carry such files is an ops decision.
- A side observation outside EXP-U52, not on the pages: in `30-qubes-air.policy` at `0fc61e9`, line 93 (`* * @tag:relay @anyvm deny`) precedes line 125 (`qubes.SshAgent * @tag:relay @tag:vault-cloud ask`), so line 125 never matches, and the policy-matrix summary has no `qubes.SshAgent` entry. It would be a fail-closed functional bug (split SSH from the relay to the vault); nobody tested it.
- After JQ-COMMUNITY-SEC posts the slchris issues, add their links to the fix-state paragraphs (see above).
- A wording to tighten in a later documentation refresh, raised by the round-3 reader: the notes page row "Signatures of the 3isec packages" could say "carry a signature with key ID `4731b36c`, the ID of unman's subkey". Only the task manager's signature was verified (in dom0, `OK`); the other five show `NOKEY` in the capture. The row already says that only the task manager was checked, so it was not changed after the final round.

## Not done

- No lab run: the brief is a write-up, and every page rests on existing runs or read-only checks.
- The Gemini-written proof-for-publish folders of EXP-U52 and EXP-U52-ver are not published (superseded by COMMUNITY-SEC-DRAFT's folder, as the review asked).
