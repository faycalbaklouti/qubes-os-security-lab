# EXP-11352-ORDER: can traffic leak through sys-firewall while it starts up or shuts down?

Lane EXP-11352-ORDER, 14 Dec 2026, 13:29Z-19:10Z. Question: ryrona2 on QubesOS/qubes-issues#11352
(comment 7688352715). Nothing was posted on GitHub, a mailing list or Matrix; no subagent was started.

## Answer

dom0 doesn't guarantee either order ryrona2 asked about: it starts a qube without waiting when the qube's net qube is
already booting, and `qvm-shutdown --force`, `qvm-shutdown --all` (which dom0 runs at system shutdown) and `poweroff`
inside sys-firewall don't wait for connected qubes. A plain `qvm-shutdown sys-firewall` is refused while connected
qubes other than preloaded disposables run. What keeps traffic in is the order inside the firewall qube: `qubes-network`
turns forwarding on only after `qubes-firewall` has created its drop-by-default tables, and turns it off before they
are deleted. On bare-metal Qubes OS 4.3.2 with stock packages, no packet that the client's rules block got through in
16 starts of a qube while its firewall qube was booting (5 with the qube sending 5.1-11.8 s before forwarding came on)
or in 23 forced shutdowns, poweroffs and kills with the qube connected. Traffic the rules block got through only when
`qubes-firewall` failed before creating its tables (2 runs with an injected import failure; once: 133 / 133 / 27
until systemd's restart 5.2 s later; every start: 1768 / 1768 / 353; open request #2248) and when it was restarted by hand (15 / 15 / 5 in 5 restarts; this
issue). Full table with code lines, counts and who can cause each case: `ANSWER.md`.

## Deliverables (lab host, this folder)

| File | What |
|---|---|
| `ANSWER.md` | the answer table (18 cases: mechanism at pinned commits, live evidence, who can cause it) and the plain answer |
| `reply.md` | the replacement text for comment 7695607994 (`<PROOF_URL>` to be replaced by the judge) |
| `queue-item.json` (copied to `JUDGE-QUEUE/items/EXP-11352-ORDER-comment-7695607994-edit.json` at 19:08Z, same sha256 291f1d54...) | the edit-in-place item |
| `reply/` | PLAN.md, FACTS.md (code facts with permalinks), CLAIMS.md (each reply sentence to its evidence), PINS.md, RESPONSES-round-1..9.md, the arbiter and confirmation questions, style-check outputs, council logs |
| `proof-for-publish/QubesOS__qubes-issues__11352__start-up-and-shutdown/` | the public proof page: README.md, runs.md (77 runs), start-timing.txt (when each start-up run's qube was started relative to the firewall qube's boot), one folder per run (events, counts between events, every arrival, firewall qube state and journal, probe log), tools, NAMES.md; role names only |
| `logs/start-runs-classified.txt`, `logs/classify_starts.py` | the same start timing from the raw runs (identical output) |
| `proof-for-publish/tracker-fix/` | a corrected `startup-shutdown-counts.md` for the earlier proof folder (two paragraphs; DIFF.txt) |
| `logs/live/`, `logs/live-runs.tgz` | the raw runs as recorded on the test machine (lab names kept; not for publishing) |
| `logs/cleanup.txt` | removal of every throwaway qube and of the work dir on the test machine |
| `code/` | mkproof.py and the test tools as run |
| `originals/`, `context/` | the comment being replaced (sha256 85ddc414..., updated 11:39:46Z) and the thread snapshot |
| `NOTES.md` | skills-loaded lines and the rule reload |

Proof folders to publish (judge, with `publish_and_push.py`): `proof-for-publish/QubesOS__qubes-issues__11352__start-up-and-shutdown/`;
then apply `proof-for-publish/tracker-fix/` with `gate_push.py`.

## Evidence tiers

- Code: read at the commits shipped in Qubes OS 4.3.2 (PINS.md): qubes-core-agent-linux v4.3.48 `e1cf5585`,
  qubes-core-admin v4.3.53 `16d5a733`, qubes-core-admin-client v4.3.36 `57a4b6c6`, qubes-core-qrexec v4.3.15
  `205db68a`, qubes-core-admin-linux v4.3.26 `261db2ec`, qubes-core-qubesdb v4.3.3 `aeb3c8d8`. The template's
  `firewall.py` sha256 (1c7f00bc...) matches v4.3.48.
- Code re-checked in the resumed session (18:50Z-19:00Z) at the same commits, for every sentence of the reply and for
  ANSWER.md row 14's lost-QubesDB-connection case (qubes-core-qubesdb v4.3.3 `aeb3c8d8`, python/qubesdb.c#L307-L308,
  #L422-L430, #L559-L572: the daemon dies without cleanup() and keeps its tables). Nothing needed a change.
- Live: bare-metal Qubes OS 4.3.2 (the shared perf3bm dom0, boot_id 3b9fd373-11cb-4d5b-96c0-b7f82e6a8b4d, KSM off),
  stock dom0 packages (qubes-core-dom0 4.3.53-1, `rpm -V` clean) and a clone of the stock fedora-44-xfce template
  (qubes-core-agent 4.3.48-1.fc44, `rpm -V` clean apart from the proxy config) with only a probe unit added. 77 runs,
  13:55Z-14:56Z. Recording: an AF_PACKET sniffer in the upstream qube, stamped by dom0 (no tcpdump in the stock
  template, so no pcap). IPv4 only.
- Not run: IPv6; a real `qvm-shutdown --all` or system shutdown (shared machine; the runs forced the qube and its
  firewall qube in one call instead, the path `--all` takes); a Debian template; memory exhaustion of the firewall
  qube. The stress runs show only what was tried.

## Who did what (models)

- Code analysis, test design and runs, ANSWER.md, the proof page text, reply.md, CLAIMS.md and the responses of
  rounds 1-8: anthropic/claude-opus-5-5, 13:29Z-18:37Z.
- Gemini span: the resume note says an Anthropic availability error moved the lane to the fallback chain at
  18:37:26Z until the orchestrator's writer guard stopped it. The transcript holds one turn by
  ai-gateway/gemini/gemini-4-neon in that span. It ran one read-only command that waited for the round-9 critics and
  listed their folder, and it wrote no file: nothing in the lane folders on either host or in the council folder
  changed after 18:37:26Z apart from the lane driver's own logs (out.jsonl, err.log, prompt.md, started.at,
  attempt-1/). Files rewritten as Claude: none, since every file was already Claude's. The disclosure line doesn't
  name Gemini for this turn, because the turn did none of the steps it lists.
- Resumed session from 18:40Z: Claude Opus 5.5, through the anthropic route and, after a provider error at about
  18:47Z, through the ai-gateway-anthropic route (the same model). It re-checked the code behind every reply sentence
  and ANSWER.md row 14, answered round 9 (RESPONSES-round-9.md), fixed CLAIMS.md's bullet references, updated
  queue-item.json, wrote this SUMMARY.md and STATUS and queued the item. It changed no public text: reply.md, the
  proof README and the tracker fix are the files rounds 7-9 reviewed.
- Session files at 19:05Z: the 13:29Z session holds 307 assistant records by anthropic/claude-opus-5-5 and 1 by
  ai-gateway/gemini/gemini-4-neon; the 18:40Z session holds 18 by anthropic/claude-opus-5-5 and 13 (and later ones)
  by ai-gateway-anthropic/claude-opus-5-5.
- Council critics: openai/gpt-6.3-astra, ai-gateway/gemini/gemini-4-neon, anthropic/claude-fable-5-2 in all nine
  rounds. Each critic's own omo session holds only its configured model in every round (rounds 1-3 in
  RESPONSES-round-3.md, rounds 4-7 counted from the session files, round 8: Fable 13, GPT 12, Gemini 12 assistant
  records; round 9: Fable 13, GPT 13, Gemini 14); no refusal fallback answered.
- The critics found two count errors in the lane's text that the lane had missed: "2 failed starts" (two injected runs,
  one of them with many failed starts; Fable, round 5) and 4 of 20 start runs that began after the firewall qube had
  finished starting (Fable, round 6, from the raw logs). Both were verified against the run logs and fixed.
- Reused: the start-failure injector `sitecustomize.py` from the published EXP-U27-ver proof (that lane ran on Claude
  Fable 5.2), unchanged (sha256 1514b646...).

## Council record

`/srv/qubes-lab/runs/completion-20261212/COUNCIL/EXP-11352-ORDER-reply` (aws2: `/srv/lanes/council/EXP-11352-ORDER-reply`).

| Round | Kind | Result | Outcome |
|---|---|---|---|
| 1 | plan | blocking, 11 points | all answered; all three critics chose the in-place edit |
| 2 | reply | blocking, 10 points | all answered, text revised |
| 3 | reply | blocking | all answered, text revised |
| 4 | reply | blocking, 5 points (Fable 0) | two wording faults fixed; the writer rule and the proof placeholder went to the arbiter |
| 5 | arbiter (`--question`) | blocking, 1 point (Fable: "2 failed starts" counted runs) | fixed with Fable's wording; writer: option (a) by Fable and Gemini (GPT: hold), proof: option (a) by all three; followed, see round-5/RESPONSES.md |
| 6 | confirmation on sha256 8659020d... | blocking: GPT 1 (the writer condition must cover the proof page), Fable 1 (4 of the 20 "while booting" starts began after the boot) | both fixed; the count checked against every run's log and corrected to 16 everywhere |
| 7 | confirmation on sha256 061b72b0... | blocking: Gemini 3, all in queue-item.json; GPT and Fable ready; all three found no fault in the reply and recounted 16 | conditions restructured into path O and path F, scan before push, tracker fix after the PATCH, council field filled |
| 8 | confirmation on the same bytes | blocking: GPT 2 (path F named only the models whose sentences remain, and repeated the publication of conditions 2-6); Gemini and Fable ready; all three found no fault in the reply | both fixed in queue-item.json with the single pipeline Fable proposed; CLAIMS.md stale cells fixed; user_acceptance field added |
| 9 | confirmation on the same bytes | clean: 0 blocking points (GPT ready, Gemini ready, Fable ready after the non-blocking changes) | non-blocking points answered in RESPONSES-round-9.md: queue-item.json tightened (hash and placeholder checks before any push, the style-check wrapper with --repo, hold on an unclean posting-time round or an unnamed critic model, source of the user's acceptance), CLAIMS.md bullet references fixed; reply.md unchanged |

The queued text is reply.md, sha256 `061b72b0aa69f7eb2967ea228837362f8fc7ac6210a0911078c5d8dc2053c299`, byte for byte
the artifact of rounds 7, 8 and 9.

## For the orchestrator and the judge

- First: ask the user whether they accept the three Opus-written texts (the reply, the proof README and the two
  changed paragraphs of the counts page) as they are, which is path O in the queue item. Until the edit goes out, our
  live comment still says that no connected qube can make `qubes-firewall` fail, which was never shown. Without that
  acceptance the judge closes the item and the orchestrator starts a Fable 5.2 writer lane (path F).
- Writer rule (arbiter round 5, recorded as posting condition 1 in the queue item): the user's rule of 14 Dec names
  Claude Fable 5.2 first for user-facing prose. The brief (13:29Z) named Claude Opus 5.5 for this reply, before that
  rule, and the lane can't start a writer lane, so the text is Opus's and its disclosure line says so. The text is not
  posted as it stands unless the user accepts the Opus-written reply in words; otherwise the orchestrator starts a
  Fable 5.2 writer lane from reply/FACTS.md, reply/CLAIMS.md, ANSWER.md, the proof README and the council record, and
  that text gets its own disclosure line and a clean council round.
- Other posting conditions in the queue item (path O): before any push, check the hashes of the three staged files
  and the council field, run the style checks through the wrapper and scan the staged proof folder; publish it and
  check the published page's counts and links; replace `<PROOF_URL>` (the only byte change) and run one clean council
  round on the resolved text, holding the item if that round isn't clean or a critic session holds a model the
  disclosure line doesn't name; re-read the thread and compare the live body with original_sha256 just before the
  PATCH; apply the tracker fix only after the PATCH succeeded.
- The reply is a correction of our own posted comment, requested by the brief and promised to ryrona2 in our comment
  7688371138; it is not a new post. It is a non-security answer (no attacker; the stop/restart case needs root in
  sys-firewall).
- Duplicate check: no other queue item, lane or judge folder targets comment 7695607994 except the finished
  JQ-11352-EDIT (the 11:39Z edit this text replaces). The thread had 10 comments, ours last and unchanged, at 14:59Z,
  16:1xZ, 17:50Z and 19:03Z; at 18:45Z the only other queue file naming the comment was the finished
  done/EXP-U27-11352-link.md.
- Count corrected in round 6: Fable 5.2 found from the run logs that 4 of the 20 start runs first labelled "while its
  firewall qube boots" (A1-fw-d6, d8, d10, A3-dfw-d6) had their start request 1.1-5.1 s after the firewall qube had
  finished starting. I checked all 20 (`logs/start-runs-classified.txt`, from `logs/classify_starts.py`): 16 started
  while it booted, 4 after. Everything now says 16; `summarize.py` takes a start-up run's label from the firewall
  qube's state in that run's own events.log, and the README lists the 4 later starts in their own row.
- Earlier claim withdrawn: our comment and the old counts page said no connected qube can make `qubes-firewall` fail.
  Not shown; the reply drops it and the tracker fix scopes the page's sentence.

## Findings for the tracker (non-security; no queue items)

1. qubesd raises an unhandled exception when a qube is started while its net qube is shutting down
   (`qubesdb.Error: (104, 'Connection reset by peer')` from `reload_connected_ips()` in the client's pre-spawn hook,
   net.py#L564 in the traceback); the user sees "Got empty response from qubesd" instead of an error message. No
   traffic results (the start fails). Runs A4-d1, A4b-d0.6, A4b-d0.9; `a4-qubesd-exception.txt`.
2. A netvm change attaches the qube's interface before writing its rules to the new net qube, and nothing removes a
   qube's chain from a net qube it leaves, so a qube returning to a net qube runs on its old chain until the new rules
   load (net.py#L649-L661). Not observed to let anything through in 10 runs: the rules loaded before the reattached
   interface carried traffic.
3. A failed `qubes-firewall` start still gets forwarding turned on (#2248): measured here with an early-attached qube
   (A5). The fail-closed patch for this case is the queued EXP-U27-ver PR item (not_before 15 Dec), not this lane's.

## Cleanup

All seven throwaway qubes (`e2e-11352o-*`: template clone, upstream, two firewall qubes, disposable template, named
disposable firewall qube, client) were removed at 14:57Z; no qube, directory or process left; the work dir and its
archive were deleted from the test machine at 14:59Z (`logs/cleanup.txt`). The start-failure injector was removed from
the firewall qube before that (`injector-removed.txt`). No dom0 package was changed and qubesd was not restarted. Checked again at about 18:50Z on the same boot of the
bare-metal host: no qube named `e2e-11352o-*` and no work dir.
