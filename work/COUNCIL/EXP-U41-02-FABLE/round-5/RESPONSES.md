# Round 5 (shape): responses

RESULT: clean. Gemini 4 Neon and Claude Opus 5.5 both say `ship`; GPT 6.3 Astra (one-line plan, 11 s) and Gemini 4
Carbon (one-line plan, 570 s) gave no review. The code was written by Claude Fable 5.2 (edits of 19:28Z in the
worktree, branch reset to dev-queue first; transcript), so both valid critics are from other model families or another
Anthropic model than the code's writer.

Tree reviewed: 98b668852664061090841570457d85315d3df091 (see TREE.txt in this folder). Only the commit messages changed
after this round (`git commit-tree` on the same trees), so the trees of the three commits are still 0e4187d9...,
9b7e4412... and 98b66885...

Claude Opus 5.5, non-blocking:

1. The forward declaration of igb_clear_vf_mac_filters() goes away if the helper moves above igb_vf_reset().
   Rejected, as Gemini 4 Neon explains in its answer 4: the helper calls igb_del_mac_filter(), which is defined after
   igb_vf_reset() (line 8023 against 7782), so moving the helper up needs a forward declaration of igb_del_mac_filter()
   instead. The count stays one, and the current place keeps the helper next to its second caller,
   igb_set_vf_mac_filter(), and the delete helpers it uses. Opus marked it "I don't require it".
2. Patch 3, the paragraph about a VF without a host-set MAC could move below `---`. Rejected. It states the limit of
   the fix: such a VF still gets an entry of its own for any address, and the emulated 82576 then delivers the frames
   to both pools. A reader of the commit in git needs that, so as not to assume the copies are gone too. The round-4
   critic asked to keep it in the changelog with a clear "I don't know" for real hardware, and that is the current
   text. The open hardware question itself is in the cover letter (question 1).
3. Keep the i210 note below `---` of patch 3 to one sentence. Fixed: it is one sentence ("I also left alone an i210
   case that I can't test: a unicast address can still overwrite a steering entry for the same address.").

Gemini 4 Neon: no points.

Mechanical shape check (`style-check --kind shape`): no FAIL. WARN size, 50 changed non-test lines: three separate
fixes with one Fixes tag each; 13 of the 16 deleted lines are code that moves into the helper or into the ADD case; the
new logic is one call, one moved check and one condition (both critics, answer 1). WARN same-stmt
`const u8 *addr, const u8 queue,` at igb_main.c:7907: the parameter list of igb_mac_entry_can_be_used(), which now
takes the queue as igb_add_mac_filter_flags() and igb_del_mac_filter_flags() already do; a signature, not duplicated
logic.
