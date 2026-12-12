# Clarity lanes: independent judgement on what makes each issue/PR clear (user rule, 12 Dec)

The user: "for each issue/pr it needs independent judgement on what would make the thing clear and easy to review, and do
it, don't just include things to include things, the goal is to make stuff less confusing for maintainers, not add
confusion". You did not write the items you review; you judge them as a busy maintainer would and then fix them.

Read first: rule 6b in `~/.config/opencode/AGENTS.md`, the skills `clear-human-communication` and
`qubes-maintainer-review` (load both), and `/tmp/opencode/completion-20261212/BRIEF.md` (end). GitHub token:
`/home/user/ghub` (API). Tools: `/tmp/opencode/completion-20261212/add_traces.py` (re-reads the live body before an edit),
`log_action.sh` (log every edit).

For each item:
1. Read the live item: body, every comment and review, the diff (PRs), and the linked proof. Note anything a maintainer
   asked for, quoted or reacted to; that text stays as it is.
2. Judge, in a few lines written to your lane dir (`judgements/<owner>__<repo>__<n>.md`): What does a maintainer need to
   see first? Is the point clear in the first two lines? Which 3-10 verbatim lines prove the claim, and are they visible
   (not only inside a fold)? Are the trace blocks helping or burying the point (too many blocks, repeated runs, runs of
   older versions, 60 KB of logs)? Do screenshots/videos show something the text doesn't? Is anything confusing,
   redundant, stale (old SHAs, "not tested" lines that are no longer true), or raising questions the item doesn't answer?
   Is the claim still exactly what the evidence shows?
3. Apply it with one careful in-place edit: put the decisive evidence where it is seen, keep at most a few folded blocks
   that a reviewer would actually open (one per distinct run that matters: before, after, regression), replace the rest
   by a single link to the full logs, remove media that adds nothing, fix stale or confusing sentences. Keep every caveat,
   version, result and untested-scope statement. Never change the meaning of a claim, never drop text a maintainer
   quoted or answered, keep `Written with AI assistance.` as the last line on QubesOS repos, keep the official issue
   headings on qubes-issues. If an item is already clear, leave it alone and say so in the judgement.
4. Re-read the item after the edit (renders, folds balanced, under 65,000 characters) and log it.
Media: **Media formats that play inline in the browser (user rule, 2026-12-12):** pick formats a reviewer sees directly on the GitHub page without downloading anything, in every current browser, at a small size. Stills: PNG for screenshots (crisp text), or lossless WebP when a PNG is large; no JPEG for UI. Motion: animated WebP (`ffmpeg ... -c:v libwebp -loop 0 -q:v 70`, or `img2webp`), embedded as an image (`![...](https://github.com/<owner>/<repo>/raw/<sha>/<path>.webp)`), looped, at the lowest frame rate that keeps the sequence readable (1-5 fps for UI) and downscaled only as far as text stays legible; aim for a few MB at most. Avoid GIF (heavy, 256 colours). Don't rely on MP4/WebM links in issue or PR bodies: files from a repository don't get an inline player there and may download instead; keep such a file in the proof folder only if it adds something the WebP can't (for example full resolution), and say so next to the link. Terminal sessions are shown as verbatim text in code blocks, not as video; an asciinema `.cast` is supporting material at most. The point is the reader's effort: whatever helps review must open instantly where the reader already is.
Never post comments, never touch items authored by others, skip closed items. Final message: table of items with
"changed" (what, in one line) or "left as is" (why).
