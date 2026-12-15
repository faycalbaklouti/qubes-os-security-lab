# REV-999-BODY: PR description, title and reply for the reworked QubesOS/qubes-core-admin#999

Status: done. Texts written by Claude Opus 5.5 and council-checked through five rounds; the last round (arbiter) is
`RESULT: clean` (3 valid critiques, 0 blocking points) on the exact bytes queued (`body.md` sha256 f8e3ea0a...,
`reply.txt` sha256 10f03469...). Queue item `JUDGE-QUEUE/items/REV-999-DEDUP.json` updated in place with this lane's
keys. Nothing was pushed, posted or published.

## What is here (lab host: /srv/qubes-lab/runs/completion-20261212/REV-999-BODY/)

| file | what |
|---|---|
| `body.md` | the new PR description, exactly as it should be posted once the two proof placeholders are filled |
| `title.txt` | the new title, `firewall: schedule rule expiry on load and clone [sec:mid]` (commit subject plus tag) |
| `reply.txt` | the one reply to Marek (meant for review thread r4892618763, see "Reply placement") |
| `PLAN.md` | options, trade-offs, maintainers' preference with evidence, decisions after each round |
| `RESPONSES-round-1.md` ... `RESPONSES-round-5.md` | every critic point answered (copies are in the council folders) |
| `NOTES.md` | skills and guide loaded, facts checked with their sources, writer-model route, one sentence per checker warning |
| `style-check-body.txt`, `style-check-body-filled.txt`, `style-check-reply.txt`, `style-check-title.txt` | final checker output |
| `prose.md`, `trailer.md`, `build_body.py` | the visible text and the script that builds `body.md` with the folds from the proof folder's raw logs |
| `fold1-commands.sh` | the first fold's command block cut from `body.md`, for `bash -n` (exit 0) |
| `proof-README-as-published.md` | the proof README as REV-999-PROOF had rewritten it (its working copy, 21:2x UTC), which rounds 4 and 5 checked the body against |
| `body.filled-check.md` | `body.md` with a dummy 40-character commit in the proof links, used only for the size and style checks |
| `update_item.py` | the script that added this lane's keys to the queue item |

## Body in short

Visible text, six short paragraphs: what breaks (a temporary rule stays in force past its expiry if qubesd restarts
before it expires or a disposable inherits it; `qvm-firewall` no longer lists it, the net qube keeps applying it);
security grounds (a compromised qube keeps the network access an expired accept rule gave it; opt-in; an update of
`qubes-core-dom0` restarts qubesd; both cases reproduced on 4.3.2); cause and fix (only `save()` starts the expiry
timer; loading and cloning now start it; the callback skips a removed qube and calls `save()` without reloading;
`save()` drops expired rules from `self.rules`); changes beyond the fix (qubesd loads every firewall at start, warns and
starts anyway on a broken `firewall.xml`, using that firewall still fails); verification (this commit's two qubesd files
backported to 4.3.53 as an RPM: stock kept the rule 10 minutes after expiry in the restart case; with the commit the
rule was gone from QubesDB within 0.1 s in both cases and no ping passed 8 s after; main not run live); unit tests, the
`test_006_auto_expire_rules` change and the 4.3 backport. About 475 visible words, of which about 85 are the trailer
lines. Then four folds, one per run, built from the proof folder's raw logs: Before (the commands of both scripts
written out and checked with `bash -n`, the stock run, qubesd's firewall journal lines, the 10-minute run), After (with
the Traceback note backed by `journal-traceback-2-after-patched.txt`), Stock put back (with the package swap record),
Unit tests and lint (base and fix output, the nine single-piece reverts, whole-suite summaries with the failure-reason
counts, lint). Left out, each marked where it happens: the per-run header line that carries the KSM state (D2.5),
pytest's warnings summary and the release4.3 block (linked), to stay under GitHub's limit. Then
`Fixes QubesOS/qubes-issues#11319`, the model line and `Written with AI assistance.` last.

## Before the judge posts: fill the proof links

`body.md` contains `<PROOF_URL>` once and `<PROOF_BASE>` 21 times, because the proof folder isn't published yet
(push.md step 8). After REV-999-PROOF has written its rewritten folder back to
`REV-999-DEDUP/proof-for-publish/QubesOS__qubes-core-admin__999/` and that folder is published as
`proofs/QubesOS__qubes-core-admin__999/` at tracker commit `<SHA>`:

    sed -i -e 's#<PROOF_URL>#https://github.com/faycalbaklouti/qubes-os-security-lab/blob/<SHA>/proofs/QubesOS__qubes-core-admin__999/README.md#g' \
           -e 's#<PROOF_BASE>#https://github.com/faycalbaklouti/qubes-os-security-lab/blob/<SHA>/proofs/QubesOS__qubes-core-admin__999#g' body.md

Then check:

1. The folds still equal the published logs: `python3 build_body.py <published proof dir> prose.md trailer.md
   /tmp/check.md && cmp /tmp/check.md <body.md before substitution>` (run in this lane dir). The body was built from
   REV-999-PROOF's working copy (aws2 `/srv/lanes/REV-999-PROOF/work/QubesOS__qubes-core-admin__999/`); every log it
   quotes is byte-identical to the lab-host folder as of 21:5x UTC, and two linked files exist only in that working copy
   so far (`logs/unit/full-suite-failure-reasons.txt`, `logs/live/journal-traceback-2-after-patched.txt`).
2. `grep -c '<PROOF_' body.md` is 0, and all 21 linked files exist at the tracker commit.
3. `style-check --kind pr-body --repo QubesOS/qubes-core-admin --title "$(cat title.txt)"` on the substituted bytes has
   no FAIL (the dummy-commit copy `body.filled-check.md`: 0 FAIL, 1 WARN on the model line).
4. The size stays under 65,536 characters (61,890 with a 40-character commit).
5. The verdict's `body_sha256` is taken on the substituted file. The substitution is the only change allowed after the
   council; any other edit needs a new council round.

## Reply placement

The reply answers Marek's inline review r4892618763 (his duplication remark there, and the design he sketched), and our
11 Dec reply in that thread describes deleted code, so it belongs in that thread (all round-1 critics; Ben on
desktop-linux-manager#338). Post it with
`POST /repos/QubesOS/qubes-core-admin/pulls/999/comments/4892618763/replies` and body = `reply.txt`. The executor
(`resubmit_apply.py`) posts `reply_file` only as a top-level issue comment. The text is written for the thread ("my
earlier reply to your review", "as you suggested"); if it ever has to go top-level, the first sentence needs to name the
reviewer and the thread (Gemini 4 Neon, round 4), which is a text change and needs a new round. The `domain-load`
thread (r4892909983) needs no reply: our 11 Dec reply there still matches the commit.
If Marek answers the question with yes, the code lane moves the removal and the next-expiry computation into
`_expire_rules()` as he sketched (C6.3), without arguing.

## For the judge

- Live PR re-read anonymously at 14 Dec 20:50 UTC: open, head `cbb0d31331fbda6254abc3334a99444c07b8b0e8`, branch
  `fix/firewall-expire-reload`, base `main`, title and body unchanged since the snapshot; newest activity is the Codecov
  comment update of 11 Dec 20:06:36 UTC, newest by a person Marek's inline comment of 11 Dec 19:37:26 UTC. These are
  the `pr_head_seen` and `last_other_activity_seen` values for the verdict.
- Upstream `main` is `a9419362` (4 commits after the revision's parent `54618967`, none in the four files of the
  commit; `git ls-remote` 18:47 UTC). The executor keeps the parent, so the pushed tree stays `66e8a93b`.
- Size: the final commit is +111 -14 (code +32 -12). The brief's "+116/-14" was the first shape round's commit
  (`8369478a`); the reply uses +111 -14.
- Kind: `sec:mid` stays as on qubes-issues#11319. The data-leaks page says the firewall "is not intended to be a
  leak-prevention mechanism", so the grounds claim only that the user's time limit on the qube's network access fails,
  never leak prevention. The kind is the judge's call.
- The restart claim ("a `qubes-core-dom0` update does" restart qubesd) rests on `%systemd_postun_with_restart
  qubesd.service` in `rpm_spec/core-dom0.spec.in` (main and v4.3.53), not on the proof page.
- The proof README as REV-999-PROOF rewrote it ends `Models used: finding by an unrecorded model, ...`, while the body
  says `finding by Gemini 4 Carbon`. The current `RESUBMIT-ATTRIB/attribution.json` (DEEP-ATTRIB, 15:40 UTC) records
  the finding from the 1 Dec audit session's transcript, all 43 messages `gemini/gemini-4-carbon`. Align the README
  before the permalinks go in (all critics of rounds 3 to 5 asked for this). The rewritten README uses "net qube" and
  backs every number the body states (0.02 s and 0.09 s, 8 s, 3 of 3, 0 of 3, 10 minutes, two context conflicts, the
  spec line for the restart on update).
- `REV-999-DEDUP/planned/push.md` still says "Not before 2026-12-15T11:43:00Z"; the queue item's `not_before` is empty
  (fixed waits dropped, 14 Dec), and push.md belongs to the code lane, so it was left as is.

## Models, per step (from transcripts and records)

| step | model | record |
|---|---|---|
| reading and analysis in this lane, 17:59-18:50 UTC | Claude Fable 5.2 (`anthropic/claude-fable-5-2`, 47 messages; then `ai-gateway-anthropic/claude-fable-5-2`, 20 messages, after a provider failure) | `/srv/lanes/REV-999-BODY/out.jsonl` on aws2 |
| all text in this lane: PLAN.md, body.md (prose, folds, trailer), title.txt, reply.txt, RESPONSES, SUMMARY.md, item update | Claude Opus 5.5 (`anthropic/claude-opus-5-5`, from 18:51 UTC, after a second provider failure) | same transcript; every write and edit of these files is from Opus 5.5 |
| text review | GPT 6.3 Astra, Gemini 4 Neon, Gemini 4 Carbon, Claude Fable 5.2 (see "Council") | council SUMMARY.md files |
| finding (1 Dec) | Gemini 4 Carbon | `RESUBMIT-ATTRIB/attribution.json`, transcript evidence |
| verification | Kimi K3 (1 Dec verifier, raw id `nebius/moonshotai/Kimi-K3`), Claude Opus 5.5 (old-head proof, L4-e2e-net), Claude Fable 5.2 (this revision's live run and tests, REV-999-DEDUP) | attribution.json; REV-999-DEDUP SUMMARY.md |
| patch | Claude Fable 5.2, from a draft by Claude Opus 5.5 (60 of 111 added lines match it); the three changed lines of `test_006_auto_expire_rules` are the same as the earlier PR head's, whose model is not recorded | REV-999-DEDUP SUMMARY.md and transcripts; snapshot diff; attribution.json (patch "unknown") |
| code review | GPT 6.3 Astra, Gemini 4 Neon, Claude Opus 5.5 (shape rounds 1-3) | COUNCIL/REV-999-SHAPE |

The `Models used:` line in `body.md` and the disclosure in `reply.txt` are filled from this table and the council
summaries. No Gemini model wrote any text in this lane.

## Council (COUNCIL/REV-999-BODY on the lab host)

Writer of every round's artifacts: Claude Opus 5.5 (`--author anthropic/claude-opus-5-5`).

| round | kind | valid critics | result | main changes |
|---|---|---|---|---|
| 1 | plan (with the drafts as context) | Gemini 4 Neon, Claude Fable 5.2, Gemini 4 Carbon (spare); GPT 6.3 Astra failed | blocking, 14 | reply moved to Marek's thread; grounds led by the compromised qube; fail-closed and removed-qube behaviour stated; exact files tested; model lines split code and text review |
| 2 | prose | GPT 6.3 Astra, Gemini 4 Neon, Claude Fable 5.2 | blocking, 5 | 10-minute claim limited to the restart case; QubesDB and ping measurements separated; reply names the helper and asks the full question; unpublished journal lines removed |
| 3 | prose | GPT 6.3 Astra, Gemini 4 Neon, Claude Fable 5.2 | blocking, 2 | failure reasons taken from the proof lane's new file; regression commands written out |
| 4 | prose | GPT 6.3 Astra, Gemini 4 Neon, Gemini 4 Carbon (spare); Claude Fable 5.2 returned no review | blocking, 1 | check 4 made runnable from run.sh, whole command block passes `bash -n`; test-work started |
| 5 | arbiter (prose) | GPT 6.3 Astra, Gemini 4 Neon, Claude Fable 5.2 | clean, 0 | none: the texts are the reviewed bytes; non-blocking points recorded in RESPONSES-round-5.md |

The first attempt at round 1 (18:58 UTC) never started a critic: it ran under an older council.py that used only slots
00 to 07, which newer processes always held. It was stopped at 19:55 UTC and run again; nothing from it is counted.

## Style-check warnings

- `body.md`: 0 FAIL; WARN S6 long_sentence on the `Models used:` line, kept because the model line has a fixed one-line
  form (D2.1). INFO items: "was gone" (an observation), "was not recorded" (inside the model line), the word count.
- `reply.txt`: 0 FAIL, 0 WARN. INFO: 130 visible words, of which about 25 are the disclosure line.
- `title.txt`: tag `[sec:mid]` at the end, 48 characters before it.
