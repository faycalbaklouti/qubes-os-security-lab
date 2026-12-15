# Responses to council round 5 (shape), REV-255-FABLE

Author of the code and of these responses: anthropic/claude-fable-5-2. Critics with a valid critique: openai/gpt-6.3-astra, ai-gateway/gemini/gemini-4-neon, anthropic/claude-opus-5-5. All three said `ship`; the round is clean.

Tree judged: f35a6e23e7554513029fef6bdf44459b9eaecf7e (`TREE.txt` in this folder). The commit that ships, e725f833, has the same tree; only its message changed after this round. `git diff --shortstat main`: `2 files changed, 32 insertions(+)` before and after.

## openai/gpt-6.3-astra

NON-BLOCKING:
- Keep both paths, the dracut helpers and every hunk: kept, nothing changed.
- Keep the L1 regression visible for the maintainer's decision: it is in the commit message, in the PR body and in the reply, which asks him about it. The UEFI runs are described as unsigned images with Secure Boot off.
- Keep the notices and the hostonly limits in the test record: they are in `test-results.md` and in the proof README.

## anthropic/claude-opus-5-5

NON-BLOCKING:
- Commit body, "has no host files" (T7): fixed in the message of e725f833. "The signed UKI has a no-hostonly image, which has to work on any host and can't carry the file."
- Comment in `module-setup.sh`, "limit LVM in the initramfs to dom0's own PVs": kept. The comment gives the purpose that both branches share. What the second branch does is said where it happens, in the header of the hook ("Let it use only the LUKS devices that the kernel command line names."). A comment that lists both mechanisms would repeat the two lines below it.
- The L1 limitation: kept visible in the PR body, and the reply asks marmarek directly whether it is acceptable for the signed UKI.
- A hostonly dom0 without a devices file, as one sentence in the PR text: not taken. Earlier upgrade runs (EXP-U25, EXP-U25-ver) show that an in-place upgrade from 4.2 creates the file in its stage 5, and a Btrfs install has no `qubes_dom0` root volume group, so the case is rare for installs this change is about. The PR's visible text keeps one limitation, the one that changes the merge decision (qubes-description-quality D6 row 5). The sentence is in the proof README.

## ai-gateway/gemini/gemini-4-neon

NON-BLOCKING:
- `style-check --kind shape` warns about 32 changed lines: the one-sentence reason is recorded in NOTES.md ("Size") and in SUMMARY.md. A no-hostonly image can't carry a host file, so the list has to be built at boot, and a dracut hook is its own file; the shape check counts 18 of the 32 added lines as code, and the comments and blank lines stay.
