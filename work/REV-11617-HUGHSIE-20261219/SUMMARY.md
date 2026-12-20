# REV-11617-HUGHSIE-20261219: summary

Decision: (b). Nothing is pushed. One reply in hughsie's inline review thread asks him the one design question that the rework depends on. It is queued as `REV-11617-HUGHSIE-20261219-reply` (kind `reply`, `in_reply_to` 4994960056, `"priority": "maintainer"`).

## State check (20 Dec, 21:00 UTC, anonymous API)

PR fwupd/fwupd#11617 is open, head 8291e6e6, `updated_at` 20:52:31Z. The newest items are hughsie's review 6432442659 (CHANGES_REQUESTED) and his inline comment 4994960056, "yet another external tool seems kinda crazy", on the PR's `openssl cms -verify` line. Before that came his PR comment 7869597400 of 19 Dec about `jcat-tool verify`. We have sent or queued no reply. The only earlier queue items on this PR are EXP-U48-01-FABLE (the PR itself, done) and EXP-U3-ver-fwupd-jcat-issue (an issue, held), so this reply is not a duplicate.

## What the Qubes code does (fwupd main 2db4da677)

- `qubes-fwupdmgr refresh` copies the metadata and its .jcat from the UpdateVM and runs `jcat-tool verify` in dom0. It then hands both files to `fwupdmgr refresh FILE JCAT REMOTE`. There `fu_engine_update_metadata()` requires every checksum and one verified signature, and it refuses metadata that isn't signed later than the remote's copy. The dom0 check adds nothing on this path.
- `qubes-fwupdmgr update-heads` downloads its own metadata: by default `firmware.xml.xz`, and in documented use custom metadata via `--url` (3mdeb's file in the tests). It checks the file only with `jcat-tool verify`, parses it and stages the ROM. fwupd never sees that metadata, which is why the PR exists.
- fwupd verifies metadata only while storing it into a remote. The D-Bus API has no verify-only call, and `fwupdtool jcat-verify FILE SOURCE pkcs7` passes a jcat that holds only a checksum, because it skips kinds it doesn't find.

## Live check (rollback-check.sh and rollback-check.log)

I ran fwupd 2.1.10 in a throwaway Fedora 45 container on the lab host (boot_id 01ef7bf1-d7c3-428f-b267-d98f2b13ad88). `fwupdtool refresh` reaches the same `fu_engine_update_metadata()` that `fwupdmgr refresh` reaches over D-Bus.

| `lvfs` holds | File handed to `fwupdtool refresh ... lvfs` | fwupd's answer | exit |
|---|---|---|---|
| nothing | stable `firmware.xml.zst` (the remote's own feed) | accepted | 0 |
| stable feed | 3mdeb Heads metadata | `new signing timestamp was 920228 seconds older` | 1 |
| stable feed | `update-heads`' default `firmware.xml.xz` | `new signing timestamp was 114 seconds older` | 1 |
| stable feed | the same stable file again | `signing timestamp was not newer` | 2 |
| nothing | 3mdeb Heads metadata | accepted, stored as lvfs's `firmware.xml.zst` (17 components instead of 4,553) | 0 |

The only Heads firmware I found is in the 3mdeb file: x230 builds 0.2.2 to 0.2.4 from September 2020. Public stable and testing metadata hold no Heads firmware. marmarek marked `update-heads` experimental in fedd851ef (2023).

## Options (non-test lines on main)

| | Change | Lines | Trade-off |
|---|---|---|---|
| A | Drop `jcat-tool verify`, `--ignore-postquantum` and dom0's `Requires: libjcat`; `update-heads` hands its download to `refresh_metadata()` before parsing | about -85/+7 | Signatures stay required, but `update-heads` fails after any normal refresh, and otherwise it swaps the stable metadata for the 3mdeb file (shown live) |
| B | As A, but `update-heads` reads its release from fwupd's verified data (`fwupdmgr --json search`); a separately configured and refreshed remote replaces `--url` | about -120/+30, docs, test rewrite | Untested; redesigns a feature marmarek maintains |
| C | Remove `update-heads` (command, module, tests, doc, 7 images) along with A's removals | about -530 | Least code; removes an experimental feature |
| D | Swap in `fwupdtool jcat-verify`, or keep the OpenSSL check | 0 / +65 | D1 still passes a checksum-only jcat; D2 is what he rejected |

## Why (b) and not the rework

The orchestrator's resume note said to take the rework unless fwupd's own check can't keep the signature requirement on the Qubes path. On `refresh` it can. On `update-heads` it can't without a maintainer choice: option A keeps signatures but breaks the command in its documented use, and options B and C redesign or remove a feature marmarek maintains. qubes-code-quality C6.3 and AGENTS.md rule 7e both say to ask the maintainer rather than guess. GPT 6.3 Astra's plan review chose (b) independently. The reply says that dom0's OpenSSL and `jcat-tool verify` checks go, explains why `update-heads` can't just hand its file to fwupd, asks him to choose between keeping the command on fwupd-verified metadata and removing it, and cc's @marmarek. The reply makes no promise about the next revision.

## Council and checks

- Round 1 (plan) with GPT 6.3 Astra: 2 blocking points, both wording, plus 5 non-blocking points. All are answered in round-1-RESPONSES.md, and its CHOICE was (b).
- Round 2 (reply, cut-only plus reader test) with GPT 6.3 Astra: clean. 5 cuts were applied, and the reader restated the lead. All are answered in round-2-RESPONSES.md.
- `style-check --kind reply --repo fwupd/fwupd` (style-checks.txt): the final text has 0 failures and 0 warnings (141 visible words). The draft's one WARN, W11 on the first sentence, is gone because cut 1 split that sentence.
- The final text is round 2's `cut-reply.md`, byte for byte (sha256 3c4685b72d9cafe07a42de9bdbe6b5d6ba8e4aa6a1b5963b8fd94438da2eabcf).

## Models per step (from this lane's transcripts)

Both attempts ran only on anthropic/claude-opus-5-5: 209 and 275 assistant messages, with no refusal fallback.

| Step | Model |
|---|---|
| State check, code reading, options, live fwupd check, PLAN.md | Claude Opus 5.5 (this lane) |
| Plan review, round 1 | GPT 6.3 Astra (openai/gpt-6.3-astra) |
| Reply text | Claude Opus 5.5 (prose_writer.py, `WRITER-OUT model=claude-opus-5-5`); one clause cut to `cc @marmarek` by Claude Opus 5.5 before round 2 |
| Reply cut and reader test, round 2 | GPT 6.3 Astra (openai/gpt-6.3-astra) |
| Code | none (nothing pushed) |

The reply's disclosure line says: "code reading, fwupd check and reply by Claude Opus 5.5, plan and reply reviewed by GPT 6.3 Astra".

## Queued items

- `JUDGE-QUEUE/items/REV-11617-HUGHSIE-20261219-reply.json`: kind `reply`, target `fwupd/fwupd#11617`, `in_reply_to` 4994960056, body `reply.final.md`, `"priority": "maintainer"`, council record `COUNCIL/REV-11617-HUGHSIE-20261219`.
- No pr-revision and no PR body edit, because of decision (b). There is no proof folder to publish: the reply links nothing, and the evidence stays in this lane dir.

## For the lane that implements his answer

Each of A, B and C removes `jcat-tool verify`, `--ignore-postquantum` and the OpenSSL check. It also drops dom0's `Requires: libjcat`, while the UpdateVM still needs it for `jcat-tool info` and `export`. Tests go in their own commit. Run `cd contrib/qubes && python3 -m unittest -v test.test_qubes_fwupdmgr` and the proof page's end-to-end check before and after the change, then the shape review on the final tree. The line counts are in PLAN.md.

## Clean-up

The fwupd clone and LVFS downloads on aws2 (168 MB) are deleted. On the lab host the container scratch folder is deleted, the Fedora image I pulled (60bbdfee) is removed, and no VM was started.
