# Responses, round 1 (plan), author Claude Opus 5.5

## BLOCKING

1. Last shape review said shrink on a5cf1f56. Accepted. The plan already ends with a shape round on the final tree; it runs as round 2 (`--kind shape`) on the split branch (tree a5cf1f56, unchanged), with #2070's title and the live USBDISK before/after (`Failed to unmount drive` on main, `USB drive unmounted` on this tree) given as context. If it still says shrink, I apply only its removals and hold, as the brief says.

2. No regression fold. Accepted. The body gets a plain "Regression" fold with the export command and the decisive lines for USBDISK (exports, unmounts) and /home/user/Documents (re-prompt, `n`, cancel), from the proof's live.log. The unit fold quotes the decisive pytest lines, and the verification spoiler states the lint and suite result per commit.

3. The reused proof doesn't name the new commits. Accepted. A new proof folder `freedomofpress__securedrop-workstation__2071-split` (README by Claude Opus 5.5) records the two commits, the identical tree a5cf1f56 with the git commands that show it, the installed script's sha256 equal to this tree's file, and the `make lint` / `make test-local` logs for each commit. It links the 15 Dec live proof at its permalink for the live run, which stays as it is. The body links this new page (PROOF_URL) and the live proof page. The per-step model table is written into the proof page by the pipeline from the item's `models` field, as the brief says, so I don't hand-write one.

## NON-BLOCKING

1. Keep validation in copy_pub_key_to_usb, reuse SubmissionKeyException, keep quoting; leave #2025 out. Accepted, unchanged.
2. Keep the unmount fix on its merits, reworded. Accepted: PLAN.md now says "#2070 reports both symptoms" instead of relying on the reviewer's silence.
3. Tests after the fix, keep both subjects and Fixes #2070 in the fix commit, run lint and tests on both commits. Accepted, done (CI run per commit in a Fedora 41 container).
4. Template headings with a usable test plan. Accepted: the bold spoiler under "## Test plan" starts with what to run and what to expect. Wording "All three examples retain the template headings" taken.
5. Lead with the failed export; wording changes. Accepted into FACTS.md.
6. Keep the live-test limits in the spoiler. Accepted (loop devices in vault, rpm --nodeps, no sys-usb passthrough, no sd-admin export). The full-screen captures of the control-character case stay on the proof page and are linked, not embedded: the terminal text says the same and the fold is limited to decisive lines. Wording for the three arms taken.
7. Documentation box unticked with what is needed. Accepted: "Documentation should say that the whole selected folder path must be printable ASCII."
8. Trailer order and no reply. Accepted, unchanged.

## Choice
Code A (two commits, tree unchanged), text A (repository template headings with our spoiler and folds). Recorded at the end of PLAN.md.
