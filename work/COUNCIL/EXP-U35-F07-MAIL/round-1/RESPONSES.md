# Round 1 (plan): answers by the author, Claude Opus 5.5

Every point of every critic, with the outcome. The text the points refer to is `work/mail.txt` (draft 3, composed from `work/mail-src.txt` by `work/compose.py`), which round 2 judges.

## openai/gpt-6.3-astra (blocks submission)

Blocking:

1. Inner mbox separator breaks extraction. Accepted, fixed. `compose.py` drops the `From <sha> Mon Sep 17 00:00:00 2001` line, so the text after `-- >8 --` starts with the in-body `From:`, `Date:` and `Subject:` lines. Checked on the message that `hsend.py --dry-run --out-dir` builds, as a single .eml and wrapped in an mbox. `git mailsplit` finds one message. `git am -c` on 00f0626f gives tree 16a0432ce6a5, author `faycalbaklouti <uugzozefng@proton.me>`, date Tue 15 Dec 2026 09:56:39 +0000, subject `drm/amdgpu: Validate blob size of GEM buffers`, and a message byte-identical to the council-passed `commit-msg.txt`. On main b8fcefb9 it applies to tree 95369d6f. PLAN.md D1 and D5 record the check.
2. Precondition drops EGL and mixes up the mapping paths. Accepted, fixed in the text: "In QEMU, that is 11.0.0 or later with an EGL display and these device options", then "From reading the QEMU source, the effect depends on the virglrenderer version that QEMU was built against", with the two build cases, and "Nothing ran on an AMD GPU or under QEMU" beside the harness description.
3. No decisive before/after evidence, no draft condition. Accepted. The mail quotes six lines from the published `harness-run.log`: the legend, both cases on main and on main with the patch, and the patched control. A script checks each line against the log (0 missing). It says "I ran the amdgpu build job and the 9 Meson tests locally in the project's CI image". The condition is a direct request: "Pierre-Eric, could you also run it with a Mesa guest on an AMD GPU before anyone merges it?" GitLab's draft flag is left to whoever opens the merge request, as Gemini 4 Neon asked (no draft-MR wording in a mail).

Non-blocking:

1. Keep A. Agreed.
2. Recipients; retire the parallel MR submission. Agreed, and Yiwei Zhang added (Neon, non-blocking 1). The queue item says that EXP-U35-F07-FABLE (the GitLab merge request) and this mail must never both go out.
3. Channel search overstated. Accepted: CHANNEL.md and PLAN.md now say "I found no published security contact", and CHANNEL.md no longer guesses about moderation ("The page says nothing about posts from non-members").
4. `[RFC PATCH]` without the tracker suffix, or the suffix on the outer subject only. Partly accepted: `[RFC PATCH]` stays, and the tag is on the outer Subject only. The in-body Subject after the scissors has none, and the test shows the commit subject without it. The tag stays outside for two reasons. The judge's mechanical check runs `style-check --kind mail --title "<subject>"` (JUDGE-QUEUE/README.md, step 3), and `check_title` fails a title without a tag, so a tagless subject would be held. And the user's rule puts the tag on every title in every project (qubes-description-quality D3.3).
5. Lead sentence, "the half-done check", the non-shareable path, the hash. The lead has the guest as subject and the two effects in separate sentences. "Half-done" is gone: the mail says "The existing check covers only the shmem blob". 3f8af0ac stays in one clause, because its author is in To: and Gemini 4 Neon asked for that pointer. The non-shareable detail is in the commit message that follows ("For a blob that isn't shareable, ...").
6. Keep the reviewed change and the visible page-size caveat. Agreed; both are unchanged.
7. Plain-text evidence, no HTML folds, disclosure above the scissors, the real writer and reviewers. Agreed. The model line now ends "commit message by Claude Fable 5.2 and Claude Opus 5.5, mail text by Claude Opus 5.5", and "review by" names this council's critics (GPT 6.3 Astra, Gemini 4 Neon, Gemini 4 Carbon).
8. Wording of the account sentence and of the note below `---`. Accepted in substance: "I don't have a freedesktop.org GitLab account, so could one of you open a merge request with the patch?" Below `---`: "Please take this patch over if the project needs a Signed-off-by: I write under a pseudonym and can't certify the DCO." C7.1 is no longer cited as virglrenderer policy.
9. Format, and checks on the serialized mail. Agreed: `style-check` runs on `mail.txt`, the file `hsend.py` sends, and the `git am` tests run on `hsend.py`'s own dry-run output.

Choice: D1 A with the separator fixed, D2 A, D3 `[RFC PATCH]`; the tag question is answered in point 4.

## ai-gateway/gemini/gemini-4-neon (blocks submission)

Blocking:

1. Inner mbox separator; `git am -c` instruction; in-body From; test .eml and mbox. Accepted, fixed as in Astra blocking 1. The mail says "Running git am -c on this mail applies the patch below the scissors line." The in-body `From:` stays, so a Mailman From rewrite can't change the author.
2. Verbatim before/after output. Accepted, as in Astra blocking 3.
3. DCO policy stated wrongly. Accepted, and checked: 65 of the 245 commits on main since 1 Jan 2026 carry a `Signed-off-by`, and none of Demi Marie Obenour's 19 (`tmp/dup/claims.out`). The note below `---` is conditional. The reason for `[RFC PATCH]` in PLAN.md D3 is now the missing AMD GPU run and the need for someone to open the merge request, not the DCO.
4. Drop the trailing tag. Partly accepted, as in Astra non-blocking 4. Your condition for keeping it on the outer header holds: a mandatory wrapper passes `--title` (JUDGE-QUEUE/README.md, step 3). The other three conditions hold too: the scissors layout is fixed, the in-body subject is clean, and the mail gives the `git am -c` instruction. The stale reason ("the merge request title of the same fix") is gone from PLAN.md, since that merge request was never posted.

Non-blocking:

1. Add Yiwei Zhang to Cc. Accepted, after checking: 118 of the 245 commits on main in 2026 (117 as zzyiwei@chromium.org), 8cb58e4 (!1636) and the !1738 fixes (`tmp/dup/claims.out`). CHANNEL.md gives the source of his address.
2. Shorten the cause and fix. Accepted: "The existing check covers only the shmem blob: 3f8af0ac brought over that half of the msm check. The cause and the fix are in the commit message below." The page-size limitation follows.
3. Precondition framing, named effects, split sentences, W11. Accepted: "a VMM that exposes the native context", with QEMU as the example read from source. The effects are named by what happens, in separate sentences, with at most one code identifier per sentence there.
4. First person, a direct question to Pierre-Eric, no handle or draft wording. Accepted for the mail: "I" throughout, "Pierre-Eric, could you also run it ...?", no `@pepp`, no draft-MR sentence.
5. Immutable permalink, encoding. Done: the link names commit 6991be2e of the tracker. `hsend.py` sends text/plain; charset=utf-8, 8bit, never reflowed (checked in its source). URLs and diff lines aren't wrapped.
6. Model line for this lane. Done, as in Astra non-blocking 7.

Choice: the same as above. Yiwei Zhang is added, and the tag is kept on the outer subject only, under your own condition.

## ai-gateway/gemini/gemini-4-carbon (timeout)

It timed out after 900 s and wrote no critique (its file holds only its opening line), so it counts as no review and there is nothing to answer. The round has two valid critiques from two families other than the author's (OpenAI and Google), with 7 blocking points, all answered above. Round 2 judges the revised mail.
