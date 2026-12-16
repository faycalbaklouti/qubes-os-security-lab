# Clarity lanes: independent judgement on what makes each issue/PR clear (user rule, 12 Dec)

The user: "for each issue/pr it needs independent judgement on what would make the thing clear and easy to review, and do
it, don't just include things to include things, the goal is to make stuff less confusing for maintainers, not add
confusion". You did not write the items you review; you judge them as a busy maintainer would and then fix them.

Read first: rule 6b in `~/.config/opencode/AGENTS.md`, the skills `clear-human-communication` and
`qubes-maintainer-review` (load both), and `/tmp/opencode/completion-20261212/BRIEF.md` (end). GitHub token:
`/home/user/ghub` (API). Tools: `/tmp/opencode/completion-20261212/add_traces.py` (re-reads the live body before an edit),
`log_action.sh` (log every edit).

Also load `qubes-description-quality`, run its D6 filter and `~/.omo/agent/skills/qubes-description-quality/tools/style-check` on every item (and `qubes-code-quality` C8 on PRs); length is reference data, and D0 decides what stays visible.

For each item:
1. Read the live item: body, every comment and review, the diff (PRs), and the linked proof. Note anything a maintainer
   asked for, quoted or reacted to; that text stays as it is.
2. Judge, in a few lines written to your lane dir (`judgements/<owner>__<repo>__<n>.md`): What does a maintainer need to
   see first? Is the point clear in the first two lines? Which 3-10 verbatim lines prove the claim, and are they visible
   (not only inside a fold)? Are the trace blocks helping or burying the point (too many blocks, repeated runs, runs of
   older versions, 60 KB of logs)? Do screenshots/videos show something the text doesn't? Is anything confusing,
   redundant, stale (old SHAs, "not tested" lines that are no longer true), or raising questions the item doesn't answer?
   Is the claim still exactly what the evidence shows? For a `[sec:...]` item: do the first lines say on what grounds it
   is a security issue (who the attacker is and what they control, which boundary they cross, the precondition, what was
   shown)? A maintainer must see why from the description alone; if not, add two or three plain sentences there (user,
   14 Dec: "Always clarify under what grounds you're labeling things as a security issue").
3. Apply it with one careful in-place edit: put the decisive evidence where it is seen, keep at most a few folded blocks
   that a reviewer would actually open (one per distinct run that matters: before, after, regression), replace the rest
   by a single link to the full logs, remove media that adds nothing, fix stale or confusing sentences. Keep every caveat,
   version, result and untested-scope statement. Never change the meaning of a claim, never drop text a maintainer
   quoted or answered, keep the one-sentence `Written with AI assistance: <what the AI did and what was checked by hand>.` (on a PR also naming the models that wrote the code and the text and those that reviewed them, taken from the judged per-step table on the proof page; user, 16 Dec: "it's still useful to say which models on the PRs"; check that the models named match that table) as the last line (items written before 15 Dec may keep the older `Models used:` line and `Written with AI assistance.`), keep the official issue
   headings on qubes-issues. If an item is already clear, leave it alone and say so in the judgement.
4. Re-read the item after the edit (renders, folds balanced, under 65,000 characters) and log it.
Media: **Media that plays inline in the browser, in open formats (user rules, 2026-12-12; GitHub behaviour checked 12 Dec):** whatever helps review must open where the reviewer already is, with no download, in every current browser, preferring open, royalty-free formats. Show a sequence as a real video, never as an animated image (GIF, animated WebP or APNG): a player lets the reviewer pause, seek and go full screen, which is better for review. Encode WebM with the VP9 codec, which plays in Chrome, Edge, Firefox, Safari 16+ and iOS 17.4+ (`ffmpeg -framerate <fps> -i frames/%05d.png -c:v libvpx-vp9 -crf 32 -b:v 0 -row-mt 1 -pix_fmt yuv420p -an -cues_to_front 1 <descriptive-name>.webm`, even dimensions, text legible, at most 10 MB). Not AV1 (Apple devices play it only with a hardware decoder); H.264 MP4 only as a fallback if a reviewer reports that the WebM doesn't play. Upload it as a GitHub attachment with `gh_attach.py` (`/tmp/opencode/completion-20261212/gh_attach.py`, tracker copy `ops/tools/gh_attach.py`): it uploads to our tracker, and the URL plays in upstream issues, PRs and comments and in Markdown files such as READMEs. GitHub shows the player only when the bare `https://github.com/user-attachments/assets/<uuid>` URL stands alone in its own paragraph: image syntax around a video gives a broken image, a URL inside a sentence is only a link, `<video>` tags are stripped, and a video linked from a repository (raw or LFS) never plays inline and downloads as a file. The player shows the file name as its title, so name the file descriptively, and keep the original in the tracker proof folder. An upload that no public page uses yet answers 404 to logged-out readers, so mails link the issue, PR or proof page that shows the video. Stills: PNG (lossless WebP when a PNG is large), embedded with `![alt](url)`; no JPEG for UI. Terminal sessions are verbatim text in code blocks, not video; an asciinema `.cast` is supporting material at most. Details: `ops/completion-2026-12-12/MEDIA-STUDY.md`.
Never post comments, never touch items authored by others, skip closed items. Final message: table of items with
"changed" (what, in one line) or "left as is" (why).

## Maintainer-view pre-review (palainp, 12 Dec)
- **Maintainer-view pre-review and calm review replies (palainp, Qubes forum 12 Dec, post 44428/101):** our PRs answered their issue but had "no 'bird's-eye view' of the project", which leaves "a future maintenance burden with a lot of code lines that are very focused on issues", and quick fix pushes after a review left him "wondering if I took enough distance from the issue and the PR to give an approval". So: before any PR is posted, a separate reviewer agent acts as that project's maintainer, reads the repository as a whole (structure, existing helpers, conventions, related code paths) and looks for the more general fix that is still small; issue-shaped code that a maintainer would have to carry is reworked or not sent. After a maintainer's review, don't push an instant fix: redo the maintainer-view review, then push one considered revision with a short reply as soon as it is ready (no fixed waiting period; user, 14 Dec: "no need for arbitrary delays like 24h for anything"), and raise design questions with the maintainer instead of guessing. For palainp's projects (the Mirage unikernels) and any maintainer who asks the same, file the issue first and wait for the maintainers' or users' reaction before sending a PR. Fewer, better PRs beat speed (ben: "Less PRs, but more quality").
