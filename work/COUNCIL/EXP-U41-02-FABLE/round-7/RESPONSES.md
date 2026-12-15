# Round 7 (mail): responses

Round 7 judged the two-patch series, its cover letter and the private report as of 15 Dec 10:22Z, written by Claude
Opus 5.5 (refusal fallback for Claude Fable; the last edits ran on the ai-gateway-anthropic route of the same model).
No critic found a blocking point. GPT 6.3 Astra: "ready after the non-blocking changes"; it says all six blocking
points of round 6 are resolved. The configured Claude Fable 5.2 slot: "ready after the non-blocking changes"; it also
says all six are resolved; the session was answered by Claude Opus 5.5 (round-7 SUMMARY.md). Gemini 4 Neon returned an
empty file after 9 minutes (no review); the spare, Gemini 4 Carbon, answered after 20 minutes: "ready after the
non-blocking changes", all six round-6 points resolved. RESULT: clean (3 valid critiques, 0 blocking points).

Every non-blocking point is answered below. The revised texts are the artifacts of round 9. No line of code changed:
the tree is still b4085f3dfdf89999fdbc2fb1269a233d0e1f235a (`git diff --shortstat` 27 insertions, 10 deletions, before
and after), which the shape round 8 judged.

## GPT 6.3 Astra

- Round 6 points 1 to 6 resolved: agreed, kept.
- Correct the round-6 record (Gemini 4 described an intermediate wording): fixed. round-6/RESPONSES.md now quotes the
  final disclosure sentence of the commits and the `Assisted-by:` lines of the mails, with a note that it was corrected
  after round 7.
- Patch 1 and patch 2 ownership: agreed, no change.
- Patch 2 opening implies every duplicate request moves the entry, though the search can meet a free entry first:
  fixed. "A VF can take the receive address entry of another pool by asking for a MAC filter with the same address.
  With the MAC address of the PF, which is always in entry 0, the PF stops receiving frames for its own address, and
  the VF gets them." The report says "If another pool has an entry for that address and no free entry comes before it
  in the table, igb_add_mac_filter_flags() reuses that entry".
- "It also covered the removal of the second entry": fixed, "It also covered the PF removing such an address again".
  That is the reverse-order check (vf0-keeps-its-filter-when-pf-removes), which fails at the base and passes with the
  series.
- Cover letter eligibility sentence: fixed, "It needs a trusted VF or one whose MAC the host hasn't set, and igb creates
  VFs with no MAC set and with trust off." (igb_vf_configure() zeroes the MAC and sets trusted to false.)
- "Their output was the same before and after the series": fixed, "neither patch added a warning or an error to their
  output" (builds/w1-full.txt, column new = 0).
- "the guest gets them too": fixed, "the guest gets frames for the PF address".
- Report "in every arm" and tense: fixed, "Every guest ran 41ffdc2844dc." and "The PF has rejected that request ...
  since".
- Report opening: fixed. It now leads with the problem ("An untrusted guest with an igb VF can take the receive address
  entry of the PF, and the PF keeps the filters of a VF across a VF reset."), then the series reference, then the
  private handling; the temporary section stays first.
- Verification, submission and evidence points: agreed, kept.

## Configured Claude Fable 5.2 slot

- Round 6 points resolved: agreed.
- Round-6 record: fixed, as above.
- Name the tools in the commits (generated-content.rst): rejected, with the reason recorded in the review frame and
  checked again: our style check fails a model name outside a disclosure line in a commit message, and an `Assisted-by:`
  trailer makes checkpatch.pl print "Non-standard signature" and "Unrecognized email address" for each line; no tree
  (dev-queue, net main, mainline 741be8d29b7e) has `Assisted-by` in checkpatch.pl or Documentation/process. Each commit
  says that an AI code review found the bug and that AI tools wrote the patch, the test scripts and the message; the
  cover letter, which a maintainer reads before taking the patches over, names every model and its steps. GPT 6.3 Astra
  rates this form as meeting generated-content.rst.
- Clear-request paragraph: fixed, now one plain bug statement with its cause: "The request of igbvf to clear its
  filters has failed since commit 584af82154f5 (...), because the PF rejects the zero address it carries. The series
  doesn't change that, so five checks on the results page fail on every kernel."
- Count soup: partly accepted. The paragraph no longer stacks three counts in two sentences: "All 17 checks for the
  fixes failed before the series and passed with it, and the 25 checks of what must keep working passed on every
  kernel." The two numbers stay because the proof page lists the checks by these counts and a reader checks them there.
- "so the guest still got those frames": fixed, "so with the series the guest still gets the frames for the PF
  address" (the limit, in the present tense).
- "so the filter of a pool gets an entry of its own": fixed, "The PF and each VF then get their own entry for a shared
  address, as before v4.18."
- Patch 2 "The same function adds the filters of the pools": fixed, "The same function also adds the filters of the PF
  and the VFs, and for those the queue is the pool."
- Build paragraph: fixed, "Full W=1 builds of the tree stop on errors in other code, and neither patch added a warning
  or an error to their output."
- Broken wrap in the report: fixed, the paragraph is rewrapped.
- "Written with AI assistance." duplicates the `Assisted-by:` lines: rejected. Our standing rule ends every text for a
  project whose policy asks for disclosure with that line, and generated-content.rst asks for it; it is one plain
  sentence after the four lines and not a trailer.
- Code: no change, agreed.
- Choice (B2, two commits, iwl-net, private report with security@kernel.org in Cc): kept.

## Gemini 4 Carbon

- REPORT.txt tense, "They are still in the registers after the VF went down": fixed, "They stay in the registers
  when the VF goes down, when its driver is unbound and after an FLR."
- REPORT.txt names no file: fixed, the Problem section starts with "Both causes are in
  drivers/net/ethernet/intel/igb/igb_main.c." (security-bugs.rst, suspected location).
- git send-email would read the Assisted-by: lines of the cover letter as recipients: fixed. Item 1 of the temporary
  section says to send with `git send-email --suppress-cc=all` and the listed recipients as --to and --cc, and why;
  the queue item says the same. This was a real defect: git send-email collects addresses from `*-by:` lines unless
  `--suppress-cc=misc-by` or `all` is given.
- REPORT.txt kernel options without the base config: fixed, "The kernel was x86_64 defconfig with IGB, IGBVF,
  PCI_IOV, MACVLAN, VLAN_8021Q, PACKET, VIRTIO_NET, NET_NS, DEVTMPFS and BLK_DEV_INITRD built in." (the fragment
  merged on top of defconfig for the test kernels).
- Patch 2, main clause first and shorter subjects: fixed. Sentence 1 is "A VF can take the receive address entry of
  another pool by asking for a MAC filter with the same address." The commit reference moved after the verb ("The
  reuse of an entry with the same address came with commit 872f923c5b38 (...)"), "Each pool then gets its own entry
  for an address that another pool uses", and "The PF still accepts a filter for any address from a trusted VF, or
  from one whose MAC the host hasn't set".
- Choice and the six round-6 points: agreed.

## Later rounds

Round 9 judged the texts as revised for GPT 6.3 Astra and the Fable slot (15 Dec 10:47Z); the changes for Gemini 4
Carbon above came after it started and are judged in the next mail round.
