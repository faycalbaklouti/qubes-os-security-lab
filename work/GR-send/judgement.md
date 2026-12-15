# Clarity judgement: follow-up to the GRUB RFC series

Item: unsent draft `GR-e2e/followup.txt`, reply to
`<179706402945.2837119.16591537542667985791@proton.me>` on grub-devel.
Judged as a busy GRUB maintainer reading a plain-text list mail.

What the reader needs first: both patches were said to be "not built or
booted"; now they were, and nothing in them needs changing. The draft
opens with process ("Follow-up with booted GRUB tests ... since the
patches only had user-space harness runs"), so the result is not in the
first two lines. Lead with the result.

Proving lines (visible, verbatim, short):
- Patch 1: stock i386-pc serial `466: out of range pointer` + `free magic
  is broken at 0x4002000`, the `xp` dump showing the sentinel overwritten,
  and patched `invalid ELF segment size.` with the sentinel intact. The
  draft has these; keep them, cut to 2 xp lines each.
- Patch 2: stock x86_64-xen hexdump at 0x0 normal vs injected (`_start`
  bytes replaced by `xen_grub_env_alp`), patched hexdump unchanged. Keep.
  Add the empty `ENV` lines for patched vs `alpha=hello` for stock, which
  shows "no partial variables" in one glance.

Confusing or misleading in the draft:
- The patched trace shows `error: ... e2e injected allocation failure.`
  as if that were patch 2's error. That message comes from the test hook
  and the stock build prints it too. A maintainer comparing against the
  raw logs would notice. Say plainly that both builds print the hook's
  error and the difference is what happens next.
- The hook disclosure is mid-paragraph inside a 90-word sentence. Give it
  its own short paragraph: test-only, added to both builds, not part of
  the patch.
- Patch 1 paragraph packs the test setup, hex arithmetic and sentinel
  method into one sentence. Split; keep the arithmetic out (it's in the
  proof README).
- Markdown backticks in a plain-text mail; lines not wrapped at 72.
- `<PROOF_URL>` placeholder: replace with the README permalink at the
  tracker commit (8e2ac97).

Missing:
- The original's note on how to pick these up. Restore it briefly: GRUB
  takes merge requests on gitlab.freedesktop.org, we have no account and
  send under a pseudonym without Signed-off-by, so a maintainer would
  need to carry them under their own name.
- Untested scope: the draft keeps ELF64 not booted. It drops the fact
  that the hook could not reach the words_count/realloc cleanup path
  (the macro short-circuits the size argument), so that half of patch 2
  is still only covered by the user-space harness. Add one sentence;
  otherwise "every claim held" overstates what the boot showed.

Leave out: build flags, QEMU/OVMF version strings beyond one mention,
PVH physical page 0 detail (one clause is enough), screenshots (plain
text mail; they sit in the proof folder).

Keep: "Written with AI assistance." as the last line, matching the
original cover letter.
