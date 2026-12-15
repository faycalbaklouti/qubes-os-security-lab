# PRIORITY-REJUDGE-20261215

Skeptical priority re-judge of the three open `[sec:high]` items flagged in R/SEC-GROUNDS-20261214/REJUDGE.md. I judged each one from its live title and body (read through the API at 11:01 and 11:51 UTC on 15 Dec, unchanged between the reads), the evidence it links, the newer #198 revision proof and, for quBSD#13, the maintainer's commits on `main`. All three get a lower tag, and the kind stays `sec` on each. Nothing was posted, pushed or commented.

## Verdicts

| Item | Current tag | New tag | Reason |
|---|---|---|---|
| BawdyAnarchist/quBSD#13 | `[sec:high]` | `[sec:low]` | The maintainer fixed everything that made it high on `main`: both host-root `eval` paths, host `xrdb` reading the jail's `.Xresources`, the host-side `resolvconf.conf` write and the `/compat` symlink case. It stays `sec` only because item 3 is still open (with the optional `xephyr-xclip` daemon, an app in a jail can read the clipboard although the user never pasted), and its fix #14 is `[sec:low]`. |
| QubesOS/qubes-issues#11368 | `[sec:high]` | `[sec:mid]` | A compromised qube that the user gave the microphone gets audio recorded after the detach, for 64 s in the longest test, while the devices widget says the microphone is detached, in the default setup, so it isn't low. It isn't high either: the qube had the microphone already, no signal for high applies (no regression, no harm to dom0 or another qube, no data loss), and the Qubes triager's `P: default` fits that. |
| QubesOS/qubes-gui-daemon#198 | `[sec:high]` | `[sec:mid]` | It fixes qubes-issues#11368 with the same grounds and evidence, and an issue and its fix PR share the tag. The wording stays, since a PR title is its commit subject plus the tag. |

Two titles change more than their tag:

| Item | New title |
|---|---|
| BawdyAnarchist/quBSD#13 | `Jailed apps can read the clipboard via xephyr-xclip without a paste [sec:low]` |
| QubesOS/qubes-issues#11368 | `Qube can keep recording from a detached microphone by reading slowly [sec:mid]` |

The old quBSD#13 title named the fixed host-root `eval` paths, so next to `[sec:low]` it would read as host-root execution rated low. The new one names the problem still open and the optional daemon it is in, and the issue body and our 12 Dec comment keep the record of all six items. The old #11368 title had a `component:` prefix and an open-ended "live" capture. The new one names the qube as the agent and the means, and it states no duration. #198 keeps `pulse: disconnect mic stream on detach when vchan stalls` with `[sec:mid]`.

Closing quBSD#13 in favour of #14 was considered and not done. #14 covers only the paste gate, while the `chflags` question and the mount item are tracked only in #13, and the maintainer hasn't answered our 12 Dec question yet.

## Grounds, item by item

quBSD#13. On `main` at `54b18b3` (14 Dec), items 1, 2 (names), 4 and 5 are fixed by `b934f99` to `ead4e21`, `ff1a077`, `2f23ecd` and `e1a07c9`. Our 12 Dec comment already lists those commits as fixes. `d2f7fdf` (12 Dec 17:08 UTC, 40 minutes after the comment) added the `/compat` symlink check we asked about. Item 3 is still open: `c_code/xephyr-xclip.c` lines 771 and 773 still set both modifier flags to 1 on key release. The kind rests on that item alone. After Ctrl or Shift has been pressed once, a plain `v` or `Insert` typed into a jail's Xephyr window lets an app there read clipboard data copied in another one, although the user never pasted. This was shown on FreeBSD 14.5 with Xvfb (tracker proof `05c121f1`). Only setups that run the optional `xephyr-xclip` daemon are affected. The installer doesn't build it, and its header says to add it to xinitrc by hand. The i3 bindings the installer copies call `qubsd_xclip`, a separate broker with explicit copy and paste modes and no key tracking. That narrower exposure is one more reason for low. The remaining `chflags` case and item 6 are not security grounds. The `chflags` case makes host files immutable through a trusted template's symlink, with nothing read or run (D4.2), and item 6 is mount hardening.

qubes-issues#11368. Attacker: a compromised qube with the microphone attached, which controls how fast it reads its recorded audio. Boundary: the user's decision in dom0 to take the microphone away (`qvm-device mic detach` or the devices widget). Precondition: the user attached the microphone to that qube, a per-qube choice that is off by default. Shown on bare-metal Qubes OS 4.3.2 with packages built from `main`: a qube reading 37 kB/s for 70 s kept `/audio-input/<qube>` at `1` for 64,178 and 64,043 ms and got all 5 s played after the detach (881,852 and 881,850 bytes) on both `main` builds. A qube that read nothing got the 3 s between a detach and a later attach (529,052 bytes). This is the tracker proof `a1ef3c18`, `proofs/QubesOS__qubes-gui-daemon__198-revision/README.md`. No signal for `:high` in D4.4 is present: no regression, no harm to dom0 or to another qube's data, and no data loss. The issue events show andrewdavidwong set `P: default`, `C: audio`, `affects-4.3` and `pr submitted` by hand at 12:34 UTC on 11 Dec, and `needs diagnosis` at 12:37. That was a day before we added `[sec:high]` on 12 Dec 13:55, and nobody has relabelled since. Demi Marie Obenour's comment on #198 ("pacat-simple-vchan certainly should not block") supports the fix but says nothing about severity.

## Claim size: should the wording say "for about 8 seconds"?

No. The 7.6 to 8.0 s in the #198 table is what was left of the test program's slow phase, not a limit. `l2pa_guest mic 14 8 ...` reads slowly, or not at all, for 14 s counted from its own start, and `t198e.sh` detaches about 7 s after starting it. In the revision proof the same thing happened with a 70 s slow phase, and the detach took effect after 64 s. So in both tests the detach took effect only when the test program read normally again. That rules out an 8 s ceiling, but no test ran longer than 64 s, so the texts should say what was measured and claim no upper bound either way. The 11 Dec run in the #11368 body fits this: pacat logged no detach until the test closed the vchan about 51 s later, and the qube got 881,856 bytes played after the detach. One limit still holds: with the qube's own PipeWire agent stopped, the detach was late too, but no audio from after it reached `parecord`. The leak needs a qube that controls its side of the vchan, which is the attacker assumed here.

## Queue items

All three are `retitle` items in R/JUDGE-QUEUE/items/. Each carries the exact current title as `old_title`, with `old_title_sha256`, and `old_body_sha256` from the live read at 11:01 UTC. Each says to PATCH only the title and read it back. No executor applies the `retitle` kind (post_apply.py and resubmit_apply.py refuse it), so a judge applies these by hand, as judge JQ-SECKIND-CLOSE did for the 23 SEC-KIND-XFAM retitles on 14 Dec. The new titles are alone in R/PRIORITY-REJUDGE-20261215/planned/, byte-equal to `new_title`, with no trailing newline.

| Item | Target |
|---|---|
| PRIORITY-REJUDGE-20261215-BawdyAnarchist-quBSD-13 | BawdyAnarchist/quBSD#13 |
| PRIORITY-REJUDGE-20261215-QubesOS-qubes-issues-11368 | QubesOS/qubes-issues#11368 |
| PRIORITY-REJUDGE-20261215-QubesOS-qubes-gui-daemon-198 | QubesOS/qubes-gui-daemon#198 |

The #11368 and #198 items are a pair: both live titles are checked before either write, so the issue and its fix PR share the tag. If the #198 revision (RESUBMIT-CODE-gui-daemon-198) sets the #198 title first or in the same pass, it must end with `[sec:mid]`. The #198 item is then superseded without a PATCH, and #11368 is applied alone. The quBSD#13 item holds if #14 is merged or item 3 is otherwise fixed, since the new title would then describe fixed behaviour.

## Handoffs and follow-ups (outside this lane's title-only scope)

- RESUBMIT-CODE-gui-daemon-198: this is the re-judge its `title_suffix` waits for ("[sec:high] (to be re-judged)"). Its new title should be the new commit subject plus `[sec:mid]`, and the subject should use the issue's term for the condition (a qube that reads slowly) instead of "vchan stalls". Its new body replaces the current #198 lead, which says dom0 keeps recording "for about 8 more seconds" and has the lab qube name `e2e-l2-aud` in 23 places and a KSM mention in its test line (style-check `FAIL internal`, 24 findings). Its FACTS.md already has the 64 s case. The text should say what was measured (the detach takes effect when the qube reads normally again, 64 s in the longest test), cover both the slow and the paused reader with their measured times, and claim no upper bound. The subject must stay within qubes-gui-daemon's subject length (at most 60 characters, C5.1; the current one has 56).
- RESUBMIT-ISSUES-qi-3, unqueued draft body for #11368 (`work/ISSUE-qubes-issues-11368/body.md`, 14 Dec 20:40): line 7 says dom0 keeps the capture stream open "for about 8 more seconds", and line 37 says "7.6 to 8.0 s after the detach in all six runs". It predates `a1ef3c18`. It must be rewritten from those facts, with the new title, covering the slow and the paused reader with their measured times, before anyone queues it. A queue item made from it unchanged would hold on its old-title hash, so it can't overwrite the new title silently.
- All three bodies fail the `models-line` and `security-grounds` checks of style-check. These FAILs are older than this change and stay as they are for the body rework.
- quBSD#13, tracker note only: the native-path loop in `compose_flags_commands` still runs `chflags -fR schg` on paths inside the jail root without a symlink check. `git diff ff1a077 54b18b3` shows only the `/compat` guard and variable renames there. So a rootjail that turns `/usr/local` into a link to a host path still reaches host directories under `SCHG=sys`, as our 12 Dec run showed on `ff1a077`. Nothing is owed on the thread until the maintainer answers.

## Checks

Live state. Each target was read through the API at 11:01 and again at 11:51 UTC on 15 Dec, and nothing had changed between the reads: titles and bodies (sha256 in the items), state, `updated_at`, comment counts and the #11368 labels. quBSD#14 was open and unmerged with no comments, and quBSD `main` was still `54b18b3`, with item 3 unfixed.

style-check on each live body, once with the current title and once with the new one (`--kind issue` for quBSD#13 and #11368, `--kind pr-body` for #198). Both runs exit 1 on each body, because of FAILs the bodies already have. A new title adds no FAIL and no WARN on any of them, and #11368 loses its one title WARN ("issue titles carry no component prefix"). The title lengths before the tag are 67, 68 and 56 characters. The FAILs and WARNs that remain are all in the bodies, which this lane doesn't change:

| Body | FAIL (pre-existing) | WARN (pre-existing) |
|---|---|---|
| quBSD#13 | `models-line`, `security-grounds` | `lead`, W11 (7), S6 (2) |
| qubes-issues#11368 | `models-line`, `security-grounds` | `lead`, W11 (10), S6 (3), S11 (3) |
| qubes-gui-daemon#198 | `models-line`, `security-grounds`, `headings`, `internal` (24) | `lead`, S6 (4), T6 (2), W11 (5), S11 (2), W5 (1) |

Answer to every WARN: each is in a body text written before 14 Dec, none is touched by a title-only PATCH, and the body rework, or for #198 the revision's new body, is where they get fixed. The title checks themselves (`title` rows) have no WARN with the new titles.

Council (item PRIORITY-REJUDGE-20261215-titles; aws2 /srv/lanes/council/PRIORITY-REJUDGE-20261215-titles, lab host COUNCIL/PRIORITY-REJUDGE-20261215-titles). PLAN.md has the options and the decision after each round, and every round has its SUMMARY.md and RESPONSES.md, with every point answered.

| Round | Kind | Critiques (model that actually answered) | Result |
|---|---|---|---|
| 1 | plan | Gemini 4 Carbon (2 blocking), Claude Opus 5.5 in the Fable 5.2 slot (ready after changes). GPT 6.3 Astra and Gemini 4 Neon returned nothing usable. | blocking |
| 2 | prose | GPT 6.3 Astra (1 blocking), Gemini 4 Neon and Claude Opus 5.5 in the Fable slot (ready after changes) | blocking |
| 3 | prose | Gemini 4 Neon (1 blocking), GPT 6.3 Astra (ready after changes), Gemini 4 Carbon (ready). Claude Fable 5.1 in the Fable slot stopped after one line. | blocking |
| 4 | prose | GPT 6.3 Astra and Gemini 4 Neon (ready after changes), Gemini 4 Carbon (ready) | clean |
| 5 | prose, on the exact queued files | GPT 6.3 Astra, Gemini 4 Neon, Gemini 4 Carbon (all ready) | clean |

The blocking points were the stale quBSD#13 headline (GPT), the missing `xephyr-xclip` scope (Neon), and the queue format and issue/PR tag pairing (Carbon). All were fixed. Round 5 is a confirmation round. Round 4 was already clean, but one accepted point changed the quBSD#13 word order, and the queued files must equal the last clean round's artifacts. They do: the three items and three title files in the queue match round 5's inputs byte for byte (sha256 in round-5/RESPONSES.md).

Duplicates. These are our own open items, edited in place, and nothing new is filed. The only related queue items are RESUBMIT-CODE-gui-daemon-198 (open `pr-revision`, whose `title_suffix` waited for this re-judge; handled by the pairing and supersession rule) and QUBSD-14-issue13-comment (done on 12 Dec). Nothing in `docs/submissions.md` or the queue already changes these titles.

## Model record

From this lane's transcript (aws2 /srv/lanes/PRIORITY-REJUDGE-20261215/out.jsonl) and each council round's SUMMARY.md, which records the model that actually answered:

| Step | Model |
|---|---|
| Priority judgement, evidence checks (snapshot, tracker proofs, quBSD clone and commits, issue events, live reads), titles, item notes, PLAN.md, RESPONSES.md, SUMMARY.md | Claude Opus 5.5 (`anthropic/claude-opus-5-5`, 101 assistant messages). Between 10:19 and 10:23 UTC the retry engine moved 12 messages to the same model on the `ai-gateway-anthropic` route. No Fable writer ran, since Fable 5.2 is constrained and this lane is configured on Opus 5.5, and no Gemini model wrote anything. |
| Council critiques | GPT 6.3 Astra, Gemini 4 Neon and Gemini 4 Carbon. The Fable 5.2 slot actually ran on Claude Opus 5.5 in rounds 1 and 2, the author's own model, so those two count as same-family critiques. In round 3 it ran on Claude Fable 5.1 and stopped after one line. Details per round are under Checks. |
| Style checks | `style-check` tool, no model |
| Finding and verification of the underlying bugs | Not redone here. They come from the earlier lanes that filed the items and the proofs they link (tracker `05c121f1` for quBSD, `7f99c9eb` and `a1ef3c18` for #198). |

A title-only edit posts no body, so no `Models used:` line goes out with these items. If a judge records one, it is: priority re-judge and titles by Claude Opus 5.5, reviewed by GPT 6.3 Astra, Gemini 4 Neon, Gemini 4 Carbon and Claude Opus 5.5.
