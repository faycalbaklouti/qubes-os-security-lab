# PERF-QUBESD-STARTUP-20261217: summary

Answers ben-grande on QubesOS/qubes-core-admin#855 (issuecomment 7802603899, 17 Dec 10:14 UTC): study why a qubesd
restart takes so long, benchmark, open a PR that speeds up qubesd startup, and check whether the VM classes' `__lt__`
is slow when looping `app.domains`. Maintainer priority. Lane ran 21:58-23:58 UTC on Claude Opus 5.5.

## Result

`__lt__` itself is cheap; qubesd calls it far too often. Every lookup of a qube by name (`VMCollection.__getitem__`)
and every `in` check (`__contains__`) iterated over the collection, and iterating sorts all qubes. Loading qubes.xml
does about ten such lookups per qube, and every Admin API call looks up its source and destination by name. The PR
scans `self._dict.values()` for the name branch and for `in` (qubes/app.py +5 -2). UUID and object lookups stay sorted,
because `add()` doesn't refuse a duplicate UUID (council round 1).

| | main | PR |
|---|---|---|
| restart until the Admin API answers, 316 qubes (R4.4 nested, installed RPMs, 40 runs per arm) | 2860 ms (2720-3002) | 2415 ms (2326-2580) |
| same, 116 qubes | 1221 ms (1185-1311) | 1149 ms (1094-1296) |
| load of qubes.xml, bare metal, 316 qubes (50 loads per arm) | 2541 ms (2505-2614) | 2015 ms (1983-2069) |
| same, 116 qubes | 813 ms (777-853) | 736 ms (713-790) |
| same, 16 qubes | 125 ms (116-140) | 123 ms (117-146) |
| `QubesVM.__lt__` calls per load in qubesd, 316 qubes | 1,187,865 | 390,285 |

Where a restart goes on main (installed 4.4.1-1.99): 0.70 s with 16 qubes, 1.25 s with 116 known to libvirt, 4.1 s
with 116 of which 100 never started, 2.84 s with 316. The never-started case is the block extension's `domain-load`
handler (`get_device_attachments()` checks every qube for every qube; 12,699 failed libvirt lookups at 116 qubes), the
code #855 changes, so the PR leaves it alone. Other costs: 20 entry-point scans of 5.9 ms each (about 0.1 s, a
possible follow-up, not measured as a change), imports 0.24-0.27 s, the save on stop 0.09-0.16 s.

## Queued (JUDGE-QUEUE/items)

- `PERF-QUBESD-STARTUP-pr` (new-pr, QubesOS/qubes-core-admin, base main fb2b66d8, branch `lookup-without-sorting`,
  head 2e8bd66073a801a0364441485155b39d954ec2c1, tree 12a7c7a700e7b0fb700ef17fb63f81c75d287e11, bundle
  `lookup-without-sorting.bundle` sha256 a3f7e7d4..., title "Look up qubes by name without sorting them [perf:low]",
  body `pr/body.final.md` sha256 46f0c823..., ready for review, not draft).
- `PERF-QUBESD-STARTUP-reply-855` (comment on QubesOS/qubes-core-admin#855, `reply/reply.final.md` sha256 1a66674c...,
  depends on the PR; placeholders NEW_PR_URL and PROOF_URL).
- Proof folder to publish: `proof-for-publish/QubesOS__qubes-core-admin__qubesd-startup/` (210 files, 2.7 MB; README by
  Claude Opus 5.5; tracker `.gitignore` checked with `git check-ignore`: nothing ignored; no host names).

For the orchestrator: priority proposal `perf:low` for the priority judge (the gain is about 2 ms with 16 qubes, 72 ms
per restart with 116, 445 ms with 316). Ready rather than draft because the counts are deterministic and the changed
path was measured on bare metal (interleaved, KSM off); the restart A/B ran nested, which the body says. Non-security
work requested by a maintainer, so the non-security stop and the one-open-PR pacing don't apply. No file in common
with the held PERF-855-BEN-qubespr (`git merge-tree` clean). release4.3 has the same `VMCollection`; the fix
cherry-picks cleanly; no release4.3 PR.

## Duplicate check
No duplicate (logs/dup-check.log): no PR or issue of ours or anyone's on qubesd startup or the VMCollection sort.
marmarek asked the same question on #827 (21 Jul) about skipping the sort in `VMCollection.vms`.

## Commits (Claude Opus 5.5)
- 03d729bf tests: cover lookups by name with two qubes (passes on main)
- 1eadd688 Look up qubes by name without sorting them (qubes/app.py +5 -2)
- 2e8bd660 tests: check that lookups by name don't sort the qubes (fails on main)
Author and committer faycalbaklouti <133955468+faycalbaklouti@users.noreply.github.com>, unsigned for the judge.

## Verification
- Three arms: `test_010_getitem_contains_without_sorting` fails on main's code, passes with the fix, fails reverted;
  TC_30_VMCollection passes at every commit (logs/three-arms.log).
- Unit suite in the CI container: main 103 failed / 983 passed / 36 errors, head 103 / 985 / 36; the same 139 failing
  tests (container environment). black, pylint 10.00/10, mypy (same 3 errors) as on main.
- R4.4 nested lab (overlay on the kept p855 image, 8 vCPU, KSM off on host and dom0): installed RPMs built with the
  repository's spec from main and the branch, interleaved sessions (main, PR, main, PR) at 316 and 116 qubes; in every
  session `qvm-ls` output, `qvm-check`/`qvm-prefs` lookups and qubes.xml on stop (tags sorted) identical, a qube
  started, ran a command, shut down; no tracebacks; original package restored (`rpm -V`: only the /var/run/qubes mode).
- Integration tests with each package installed (116 qubes): TC_00_Basic test_000/test_100, TC_01_Properties
  test_020/test_021 pass on both; no test qubes left.
- Bare metal (Qubes OS 4.3.2, Xeon E-2386G, KSM off): release4.3 with and without the fix on PYTHONPATH, offline load,
  5 alternating rounds of 10 loads per arm at 16/116/316 qubes; read-only for the host (no package swap, no restart).
  Attempt 1 failed in setup; attempt 2 used copies not in qubesd's save order (kept, not used).
- Not tested: a qubesd restart on bare metal; R4.4 on bare metal.

## Models per step (from this lane's transcript: 1020 assistant messages, all claude-opus-5-5 via anthropic)
| step | model |
|---|---|
| duplicate check, measurements, profiles, prototype, plan | Claude Opus 5.5 |
| plan review (council round 1) | GPT 6.3 Astra (openai/gpt-6.3-astra) |
| code, tests, commit messages | Claude Opus 5.5 |
| shape review of tree 12a7c7a7 (council round 2, ship) | GPT 6.3 Astra |
| RPM builds, benchmarks, integration and unit tests, proof README | Claude Opus 5.5 |
| PR text and reply | Claude Opus 5.5 (prose_writer.py, WRITER-OUT model=claude-opus-5-5), edited by Claude Opus 5.5 |
| cut and reader of both texts | GPT 6.3 Astra |
No Gemini or other model took part; no refusal fallback answered.

## style-check (checks/style.txt), every WARN answered
- commit-msg (all three), shape: 0 failures, 0 warnings.
- pr-body: 0 failures, 1 WARN S6 long_sentence on the disclosure: the rules require it as one sentence. INFO W3
  "makes about ten lookups" is the council round's wording, kept so the posted text is the reviewed one.
- comment (reply): 0 failures, 0 warnings.
- proof README (`--kind issue`): 0 failures, 2 WARN (S11, S6) on the one-sentence disclosure with model ids, in the
  form the earlier proof pages use. render_md.py --check: 0 errors, 0 warnings.

## Council records (aws COUNCIL/)
- PERF-QUBESD-STARTUP round-1 (plan, blocking 2 -> accepted), round-2 (shape, ship).
- PERF-QUBESD-STARTUP-pr-body round-1 (prose, cut + reader, clean).
- PERF-QUBESD-STARTUP-reply round-1 (reply, cut + reader, clean).
Each round has RESPONSES.md.

## Follow-ups (not in the PR; the reply asks ben)
- A sort key in `vms()` halves a loop over `app.domains` (prototype: 55 to 32 us with 116 qubes), but states the order
  a second time beside `__lt__`.
- Reading the entry points once instead of 20 scans (about 0.1 s per start, not measured as a change).
- `__contains__` still builds a tuple per qube (167-170 us for an `in` check of the last qube with 316 qubes); not
  raised.

## Cleanup
Lab pqs shut down and its overlay /srv/e2e/pqs removed; /srv/e2e/p855 untouched (mtime 18:28 UTC). perf3bm:
/root/pqs-bm removed, no package swap there. Scratch on aws2 stays under /srv/lanes/PERF-QUBESD-STARTUP-20261217.
