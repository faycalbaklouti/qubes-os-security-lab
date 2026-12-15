# Round 6 (mail): responses

Round 6 judged the three-patch series (series-v2), its cover letter and the private report, written by Claude Opus 5.5
as refusal fallback for Claude Fable 5.2. RESULT blocking: GPT 6.3 Astra 2 points, Gemini 4 Neon 4 points. The third
critic (configured Claude Fable 5.2, answered by Claude Opus 5.5) had none. These answers and the revision were written
on 15 Dec by Claude Opus 5.5, again as refusal fallback for Claude Fable.

Diff, `git diff --shortstat` against net-queue dev-queue 41ffdc2844dc:
- before this round: 1 file changed, 34 insertions(+), 16 deletions(-), tree 98b668852664061090841570457d85315d3df091
- after it: 1 file changed, 27 insertions(+), 10 deletions(-), tree b4085f3dfdf89999fdbc2fb1269a233d0e1f235a

The diff shrank: the clear-request patch left the series (Astra, point 2). No code line changed in the two remaining
patches; their trees are the trees tested as "patch 1" (0e4187d9...) and "patches 1 and 3" (b4085f3d...) before this
round, so every result stays valid. The revised mails are the round 7 inputs (work/texts3, series-final, final3).

## GPT 6.3 Astra, blocking

1. Inconsistent rejection conditions. Fixed in the texts. igb_set_vf_mac_filter() rejects a request when
   IGB_VF_FLAG_PF_SET_MAC is set and trusted is false, and every sentence about rejection now names both conditions:
   patch 1, paragraph 3 ("The PF rejects filter requests from an untrusted VF whose MAC the host has set. Such a VF can
   still hold filters that it added while it was trusted, or before the host set its MAC."); the cover letter,
   paragraph 1 ("It needs a VF whose MAC the host hasn't set, or one that the host trusts") and question 3; patch 2,
   paragraph 4 ("A trusted VF, or one whose MAC the host hasn't set, may still ask for any address"); the report's
   opening ("If the host sets the MAC of a VF and leaves trust off, the PF rejects new filter requests from that VF"),
   its Conditions and its Workaround.
2. Patch 2 (clear request) is a functional regression fix. Accepted. It left the series and goes to our tracker as its
   own note (TRACKER-NOTES.md: what breaks, how to see it, the patch, the results), never into this mail. The series is
   now `[RFC PATCH iwl-net 0/2]`: patch 1 (reset, Fixes: 4827cc37796a) and patch 2 (entry reuse, Fixes: 872f923c5b38).
   Subjects, numbering, the cover letter, the report's tables and the proof page follow. The cover letter says in one
   sentence that the five clear checks fail on every kernel and why, so the counts on the proof page don't surprise a
   reader.

## Gemini 4 Neon, blocking

1. REPORT.txt setup instructions. Fixed. The second command says "the same five -device and -netdev options as above".
   The init scripts are described as they were, checked against the init files on the KVM host: a shell init that
   mounts /proc, /sys, /dev, /tmp and /run before the script on the test machine, and /proc, /sys and /dev in each guest.
   The host kernel options list KVM, KVM_INTEL, INTEL_IOMMU, IRQ_REMAP, VFIO_PCI and VFIO_IOMMU_TYPE1, taken from the
   build's .config, and the report says the CPU was an Intel Xeon, so KVM_AMD wasn't involved. The tools list has ping
   and dmesg, and the report says to keep both host scripts in one directory. The kernel command lines include
   loglevel=4, as in the runs, and the long -append string is built in a shell variable.
2. No observed trace in REPORT.txt. Fixed. "What the test shows" quotes three CHECK lines from the guest run before and
   after the series: the owner of receive address register 0, the frames for the PF address and the frames for the old
   filters. fill3.py copies them from results/guest-base.txt and results/guest-series.txt and asserts their values. The
   warning lines of the rejected clear request are not quoted, because that bug left the series.
3. Unwrapped 303-character disclosure line. Fixed. The cover letter and the report end with four `Assisted-by:` lines,
   one per model with its steps, and `Written with AI assistance.` (corrected after round 7: an earlier draft of this
   answer described a wrapped `Models used:` sentence, which our style check rejects on its continuation lines). No
   prose line in either mail passes 75 columns; the two -netdev command lines of the report have 76.
4. "Models used:" pseudo-tag in the commit messages. Fixed. The commit messages carry no tag line. The disclosure is a
   plain sentence at the start of the testing paragraph: "An AI code review found this. AI tools wrote this patch, the
   test scripts and this message." The model names are in the cover letter and the report, on `Assisted-by:` lines
   (corrected after round 7: an earlier draft named the models in this sentence, which our style check rejects outside
   disclosure lines). I also
   looked at the `Assisted-by:` trailer, which 6,685 commits in net/main carry since June 2025 (drivers/net uses forms
   like `Assisted-by: Claude:claude-opus-5-5`). checkpatch.pl in this tree doesn't know that tag and reports a
   non-standard signature and an unrecognized address for each such line (tested on patch 2), while the messages as
   they are pass `checkpatch.pl --strict` with only the missing Signed-off-by. The plain sentence keeps both.

## Non-blocking, GPT 6.3 Astra

- Patch 3 opening: patch 2 now opens with the symptom ("When a VF asks for a MAC filter with an address that another
  pool already uses, the PF moves the receive address entry of that pool to the VF.") and explains the matching rule
  in the next paragraph.
- "The test checks the same for a PF macvlan address": replaced with "For a PF macvlan address, a filter of the other
  VF and a VF filter whose address the PF added, the test checked that the first owner kept its entry and its frames."
- "the frames for the filters of the guest before it": now "the frames meant for the previous guest's filters".
- "A maintainer has to take them over": now "Someone has to take them over under their own name before they can be
  applied. Please do so if they look right."
- "The first question below is about that": removed.
- Selftests: both commits say "I didn't run the kernel selftests, because none of them covers igb SR-IOV."
- "only you get the scripts": now "the scripts go only to you and the kernel security team".
- "The functions are the same in net main": now "The series also applies to net main 548a0565220f and to mainline
  741be8d29b7e." (builds/apply-check.txt).
- Long model line: wrapped, see Gemini point 3.
- Build results: the cover letter adds "Full W=1 builds of the tree stop on errors in other code, with the same output
  before and after the series." (builds/w1-full.txt, new_lines_vs_stock=0).
- I350 reference and outstanding limits: the clear patch left the series. Patch 2 keeps its pre-existing limits below
  `---` (a failed request keeps its slot until reset; the i210 case), and its changelog keeps only the delivery limit
  that a reader of the commit needs (round 5, answer 2).

## Non-blocking, Gemini 4 Neon

- "no space" wording: patch 2 says "When no entry is free, the request fails with -ENOSPC, as for any new address."
  igb_set_vf_mac_filter() passes on the -ENOSPC of igb_add_mac_filter_flags() and logs the "no space for it" warning.
- Singular and plural: "the test scripts" everywhere.
- Patch 3 opening: see Astra.
- Heavy subjects: the cover letter opens "An untrusted guest can use an igb VF that it controls to take ...". The other
  three sentences were rewritten ("Such a VF can still hold filters that it added while it was trusted") or left with
  the clear patch.
- Tense: the verification sentences use the past for the runs ("With this patch the filters were gone in each case"),
  the present for driver behaviour.
- "The same happens to": patch 2 says "A VF can move the entry of a PF macvlan address or of another VF's filter the
  same way. When the PF adds the address of a VF filter to its unicast list, the entry moves from the VF to the PF."
- Report slips: fixed (scripts privately to the maintainers with the security team in Cc; the two commits with their
  subjects in series order; "No kernel change and no error injection are needed").

## Non-blocking, third critic (configured Claude Fable 5.2, answered by Claude Opus 5.5)

- "probe": now "three frames for each check".
- Fix paragraph: added as paragraph 3 of the cover letter.
- "which is the default": now "the kernel creates VFs with no MAC and no trust". igb_vf_configure() zeroes the VF's MAC
  and sets trusted to false; the sentence no longer claims anything about libvirt.
- Eight-word subject: fixed.
- "of ... of" chain: fixed.
- checkpatch: "checkpatch.pl --strict reports only the missing Signed-off-by." (builds/checkpatch.txt).
- Clear patch wording: that patch left the series; the tracker note uses the corrected first sentence.
- "Confirmed with ...": now "I confirmed the bug on an unmodified kernel, without error injection, on the 82576 that
  QEMU 8.2.2 emulates (-device igb)."
- Model names: full names everywhere, no tag line.
- i210 reason: "Without VFs, every filter that is not a steering filter uses the queue of the PF, so the new condition
  never applies there."
- Sending: the queue item hands both mails to the user to review and send (coding-assistants.rst, step 9), and the
  report's temporary section says so.
- Commands on the proof page: checked with grep; no shell prompt, qemu command line, sysfs write or `ip link set` line
  is in the published results files.

## Choice

All three critics chose B2 in igb_mac_entry_can_be_used(), separate commits with one Fixes tag each, the iwl-net tree,
the unsigned RFC and the private report to the two maintainers with security@kernel.org in Cc. Kept.
