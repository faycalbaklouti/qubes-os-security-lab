# EXP-U38-FABLE-PATCH: final patch for EXP-U38-01 in QubesOS/qubes-manager

Done. The final patch is written by Claude Fable 5.2, proven end to end on Qubes OS 4.3.2, its council
record is clean, and it is queued for a judge. Nothing was pushed or posted by this lane.

The fix: one new helper, `utils.escape_for_rich_text()`, escapes text from other qubes and wraps it in a
`pre-wrap` span, and the six places that put such text into Qt rich text call it. The seventh place, the
output of a failed template operation, stays the plain text the dialog already shows and gets only its red
error line appended.

| What | Value |
|---|---|
| Commit | `f0808070d18cef6d120f7eaa37c4485c6793fd12`, "Show text from other qubes as plain text", on `main` `55a87fe7ae5d91a0c8fa263dd2f06791cd19e06b` |
| Tree (the judge pushes only this) | `d9ac6b060d33fa877824d5f762662afb4c1da910` |
| Bundle | `bundles/qubes-manager-escape-rich-text.bundle`, ref `fix/escape-rich-text-qube-strings`; author and committer `faycalbaklouti <133955468+faycalbaklouti@users.noreply.github.com>`, unsigned, no trailers |
| Patch | `bundles/0001-Show-text-from-other-qubes-as-plain-text.patch` |
| Size | 9 files, 141 insertions, 13 deletions; outside tests and the two package lists 24 added, 13 removed |
| Queue item | `JUDGE-QUEUE/items/EXP-U38-FABLE-PATCH-qubes-manager-escape-rich-text-pr.json` (new id, see "Queue") |
| Proof folder to publish | `proof-for-publish/QubesOS__qubes-manager__escape-rich-text-qube-strings/` |
| Council | 4 rounds; round 3 (patch) and round 4 (shape, on this tree) are clean, three times "ship" |

## Results

| Check | Result |
|---|---|
| Unit arms, Fedora 44 and 41 | `main` with the new tests: 4 fail, 4 pass. Fix: 8 pass. Fix reverted: 4 fail, 4 pass. Mutations: 8, 5 and 2 of 8 fail |
| CI jobs, Fedora 44 and 41 | pylint 10.00/10; 430 passed, 1 skipped (`main`: 422 passed, 1 skipped); screenshots job passes. Cherry-pick on `v4.3.25-1`: 403 passed (tag: 395) |
| Live, official `qubes-manager-4.3.25-1` | dom0 drew the qube's SVG in 6 of 7 places and its PDF in the template description; the `line-as-marker` SVG from Qt SVG's tests killed `qvm-template-gui` (SIGSEGV in `libQt6Gui.so.6.8.3`) |
| Live, package rebuilt with the fix | text in all 7 places, 0 marker pixels; the tool keeps running; red and green texts kept |
| Live, official package again | images and crash are back; `rpm -V` clean |
| Normal use, both packages | installed template, two templates from the real `qubes-templates-itl` repository, backup, verify-only restore, ordinary errors: identical screens apart from size figures |

## Security grounds

A compromised UpdateVM (`sys-firewall` by default), or a compromised qube that holds a backup, controls the
text it sends to dom0: template descriptions, the error output of template queries, and the stderr of
`qubes.Backup` and `qubes.Restore`. That text crossed into the dom0 user session as Qt rich text, so an
`<img>` tag with a `data:` URL made dom0 decode that qube's SVG or PDF. Precondition: a default install; the
user selects a template or a template operation fails, or a backup or restore with that qube fails. Shown:
the rows above, on Qubes OS 4.3.2. Code execution in dom0 was not attempted and is not claimed. Proposed tag
`[sec:mid]`, as the verification lane rated it; the priority judge decides.

## Which model wrote which part (from the transcripts on aws2)

| Part | Model |
|---|---|
| Finding (lane EXP-U38) | Claude Opus 5.5, 615 assistant messages |
| Verification, and the reference patch `8fec450b` (lane EXP-U38-ver) | Gemini 4 Neon (230 messages) and Gemini 4 Carbon (145 messages, all its edits) |
| This lane: the patch, its tests, the commit message, the 4.3.25 cherry-pick, the live driver and stand-ins, the proof README, `traces.md`, the notes, the queue items and this summary | Claude Fable 5.2, every assistant message of the lane (2920 when this was written: 2200 as `anthropic/claude-fable-5-2`, 720 through the gateway route of the same model); no fallback model wrote anything |
| Council critiques, rounds 1 to 4 | GPT 6.3 Astra, Gemini 4 Neon, Claude Opus 5.5 |
| PR text | not written; the judge's writer does it from `facts-for-pr-text.md` |

## What changed from the verifier's patch

`DIFF-FROM-VERIFIER-PATCH.md` has the table. In short: one helper instead of three ways of escaping; a failed
template operation appends to the plain text already shown instead of converting the output; upstream CI
passes (the verifier's patch fails test collection, its test imports `qvm_template_gui`, which needs `qui`);
37 instead of 41 changed lines outside tests, 115 instead of 166 test lines; line breaks and spaces of the
shown text are kept; two places the verifier changed are left alone because no other qube's text reaches them.

## Council

Record: `/srv/lanes/council/EXP-U38-FABLE-PATCH/` on aws2 and `COUNCIL/EXP-U38-FABLE-PATCH/` here; plan,
context and all answers also in `council/`. Round 1 (plan) and round 2 (first patch) were blocking by one
critic each time, mainly because the first patch left out the "Failed to fetch template list" box; every
point is answered and the blocking ones are fixed. Round 3
(patch) is clean. After it only the commit message and two test lines changed. Round 4 (shape) judged the
exact tree `d9ac6b06` and is clean: GPT 6.3 Astra, Gemini 4 Neon and Claude Opus 5.5 each say "ship".
Nothing changed after round 4 (`council/TREE.txt` has the tree and the patch file's sha256).

## Queue

The orchestrator holds the old item (`held/EXP-U38-ver-qubes-manager-escape-rich-text-pr.md`, 17:57 UTC:
"superseded by writer lane EXP-U38-FABLE-PATCH ... Never post this version"). So the final patch is queued
under this lane's id, `items/EXP-U38-FABLE-PATCH-qubes-manager-escape-rich-text-pr.json`: bundle, patch,
proof folder, the facts the PR text must state (security grounds first), the note on what changed. The old
item's JSON now only points to the new one and has nothing to post; its hold marker is untouched and its
earlier content is in `queue-item.before-this-lane.json`. Copies: `queue-item.json`,
`queue-item.superseded.json`.

## Not tested, and warnings

Not tested: the package of `main` on a live system (`main` is 4.4.0 and needs
`qubes-desktop-linux-common >= 4.4.0`; the live package is 4.3.25 with the cherry-pick, same added and
removed lines), the Debian package build, code execution in dom0. The three Template Manager places have no
unit test, because CI can't import `qvm_template_gui`; the live run covers them.

Mechanical checks (`logs/style-and-render-checks.txt`): commit message 0 FAIL, 0 WARN. Shape 0 FAIL, 1 WARN:
38 changed non-test lines against a mark of 30, because seven places in three modules take one to three lines
each and the helper is 12 lines, 6 of them its docstring. Proof README 0 FAIL, 1 WARN: the model line is one
long sentence, and its form is fixed. Render check of the README and `traces.md`: 0 errors, 0 warnings.

## Duplicate check (14 Dec, 20:25 UTC)

No PR or issue covers this in QubesOS/qubes-manager (all 17 open PRs read; closed ones searched) or
QubesOS/qubes-issues. Tracker `docs/submissions.md` lists only #484 to #487 for this repository; each still
applies on top of the commit. Open PR #451 (not ours) also adds `tests/test_restore.py`; it conflicts with
`main` already. In the judge queue only the held old item concerns this fix.

## Non-security findings (tracker notes only, no issue, no PR)

`tracker-notes/qubes-manager-crash-dialog-drops-text.md`: the crash dialog cuts messages at the first `<`.
`tracker-notes/qubes-manager-restore-result-box-kind.md`: a failed restore whose error contains "successful"
gets the information box; reproduced on `main` and on the fix.

## Environment and teardown

Final live run: private nested Qubes OS 4.3.2 lab `u38f` on aws4 (4 vCPU, 10 GiB), dom0 boot_id
`860ab902-3239-49a9-8661-e02413565f99`, Xen 4.19.6, kernel 6.18.64-1.qubes.fc41, Qt 6.8.3. KSM off in dom0,
on in the KVM host; nothing in the proof measures time or memory. The lab was removed at 20:29:56 UTC
(`logs/teardown.log`); the first patch's lab on e2e1 was removed earlier. This lane's container images and
test trees on aws2 are removed too. Two earlier live runs (first patch; the commit before the last test
change) gave the same results; their driver logs are in `logs/live-earlier-runs/`.

## Files in this lane dir

`bundles/` (bundle and patch for `main`; bundle and patch of the cherry-pick onto `v4.3.25-1`), `logs/` (CI
jobs, unit arms, package build and diff, mechanical checks, teardown), `proof-for-publish/`, `council/`,
`facts-for-pr-text.md`, `DIFF-FROM-VERIFIER-PATCH.md`, `notes/maintainer-view.md`, `tracker-notes/`, `rpms/`
(the official and the rebuilt package), the queue-item copies, `STATUS`.
