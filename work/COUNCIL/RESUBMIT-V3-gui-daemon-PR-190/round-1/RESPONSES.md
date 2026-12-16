# Responses, council RESUBMIT-V3-gui-daemon-PR-190, round 1 (plan)

Author: Claude Opus 5.5. Critic: GPT 6.3 Astra (actual model gpt-6.3-astra), 3 blocking points, CHOICE C. The code is unchanged by this round (tree `c1befca76dec`); `git diff --shortstat origin/main` before and after: 1 file changed, 2 insertions(+), 1 deletion(-).

## Blocking

| # | Point | Outcome |
|---|---|---|
| B1 | PLAN.md overstates what C preserves: the limit is shared; next to a 64 MiB image C leaves 9,991,808 bytes and B 57,344; both raise the limit when no image is queued | Accepted, fixed in the text (no code change). PLAN.md now says C leaves the same room for other queued data next to the largest image as `main` has without one (9,991,808 bytes), and that both options raise the shared limit for all traffic. The commit message says the same in one sentence each. |
| B2 | The memory trade-off is understated: slow readers and queued traffic count too; the figures are allocation limits, not peak memory (the new buffer is allocated before the old one is freed) | Accepted, fixed in the text. PLAN.md and FACTS.md say "C permits about 10 MB more queued data than B when the qube falls behind", call the numbers buffer allocation limits, and name the realloc peak and the daemon's own copy of the image. |
| B3 | The proof is declared complete although the must-keep list isn't covered; no image above 32 MiB; screenshots (D2.7) | Partly accepted. The claims now cover only what ran on tree `c1befca7` (15 Dec): the 2560x1600 paste on `main`, the revision and `main` again; 3840x2160, 400x300 and text on the revision; the copy from a qube to dom0 in every arm. The 64 MiB case and "a qube that stops reading still gets its qubes-guid ended, now above about 77 MB" are marked as worked out from the code, not run, in PLAN.md, FACTS.md and the proof page. "No new run is needed" became "the existing runs cover the same tree". Screenshots: rejected for this PR. The repository guide asks for full-screen screenshots "for visible window/border/tray changes" (references/repos/qubes-gui-daemon.md, section 3); this change draws nothing differently, and the traces record which windows are on screen after each paste. The proof page links the earlier bare-metal full-screen screenshots of the same paste failing on the merge base. |

## Non-blocking

| # | Point | Outcome |
|---|---|---|
| N1 | Keep the change in double-buffer.c with the protocol header | Agreed, no change. |
| N2 | Reject A's compaction, growth and zero-length handling | Agreed; they stay tracker notes of the 15 Dec lane. |
| N3 | Reject D | Agreed. |
| N4 | One commit, no trailer, no invented issue line; explain the extra 10,000,000 bytes in the commit body | Accepted: the body now says why the old 10000000 bytes stay on top of the image size. |
| N5, N6 | Plan wording (S2, S6, W11) | Accepted in PLAN.md; the PR text is written separately by the prose writer from FACTS.md. |
| N7 | "What the maintainers would prefer" is an inference | Accepted: PLAN.md now says "I recommend C" and gives the evidence as the shape of the last change of this limit. |
| N8 | Keep the build, black and microphone tests; keep installed-RPM results apart from build results | Agreed; FACTS.md keeps them apart. |
| N9 | PR body shape: testing in the bold spoiler, disclosure last | Agreed; it is the 15 Dec standard the prose step follows. |

Choice: C, as the critic chose.
