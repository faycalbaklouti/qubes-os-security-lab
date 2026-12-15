# Round 10 (mail): responses

Round 10 judged the series, cover letter and report as revised for every point of rounds 7 and 9 (artifacts of 15 Dec
11:11Z, kept byte for byte in the inputs). Author: Claude Opus 5.5 (ai-gateway-anthropic route), as refusal fallback for
Claude Fable. RESULT: clean (3 valid critiques, 0 blocking points): GPT 6.3 Astra and Gemini 4 Neon "ready after the
non-blocking changes", the spare Gemini 4 Carbon "ready" with no point at all. The configured Claude Fable 5.2 slot
(answered by Claude Opus 5.5) wrote only a one-line plan, no review.

The code is unchanged: tree b4085f3dfdf89999fdbc2fb1269a233d0e1f235a, `git diff --shortstat` 27 insertions and 10
deletions before and after; the shape round 8 judged it. The texts revised below are judged again in round 11.

## GPT 6.3 Astra

No blocking point; "ready after the non-blocking changes".

- Patch 1, "but it keeps these filters" can point back at the VLAN and multicast filters: fixed, "the PF resets the
  VLAN and multicast filters of the VF but keeps its extra unicast filters".
- Patch 2, "The PF still accepts a filter for any address" is wider than the checks in igb_set_vf_mac_filter() (valid
  address, a free slot): fixed, "The PF still lets a trusted VF, or one whose MAC the host hasn't set, request a filter
  for any valid unicast address".
- Patch 2's note below `---` mixes the slot accounting with the failure condition: fixed, "if no receive address entry
  is free, the failed request still keeps its slot in the VF filter list until the VF is reset".
- "I tested" (cover letter) and "I confirmed" (both commits) say the person who sends the series ran the tests, while
  AI agents did: accepted and fixed everywhere. The commits say "AI tools wrote this patch, the test scripts and this
  message, and ran the tests. The tests confirmed the bug on an unmodified kernel, ..." and "The kernel selftests didn't
  run, because none of them covers igb SR-IOV." The cover letter says "AI tools wrote the patches, the test scripts and
  this text, and ran the tests. The tests ran on net-queue dev-queue 41ffdc2844dc ..." and "The tests reproduced both
  bugs on the emulated 82576. Real hardware wasn't tested." The report says "The tests used the 82576 ...", "It ran from
  a small initramfs ...", "By threat-model.rst this is a regular bug ..." and, before its Assisted-by lines, "AI tools
  wrote this report, the scripts and the patches, and ran the tests." patch 2's note says "The patch also leaves alone
  an i210 case that QEMU can't test". First person stays only where the sender speaks for themself: the pseudonym and
  the takeover request, what real hardware does ("I don't know which pools ..."), and the two design questions. The
  tracker patch's message has the same fix.
- Stable: fixed, "The bugs date from v4.12 and v4.18. Please consider both fixes for stable once they are merged."
- REPORT.txt temporary section, "If there is none, delete both words": fixed, "Publish the proof page first and replace
  the placeholder with the commit permalink of its README. Don't send either mail without that link." The queue item
  says the same.
- "Send a copy to yourself first" conflicts with our own-address mail watcher: fixed, "Send a test copy to a throwaway
  mailbox first, not to the address you send from." (AGENTS.md section 7.)
- Patch structure, verification, presentation and submission format: agreed, kept.
- Choice (B2, two patches, three questions): kept.

## Gemini 4 Neon

No blocking point; "ready after the non-blocking changes".

- Patch 2, "The reuse of an entry with the same address came with commit 872f923c5b38" has a nominal subject:
  fixed, "It has reused an entry with the same address since commit 872f923c5b38 (...). The reuse lets a steering
  filter override the steering of an existing entry." (It is igb_add_mac_filter_flags(), the subject of the sentence
  before; two sentences, so the style check's length warning is gone too.)
- REPORT.txt Problem item 2, the last two sentences have no agent: fixed, "A VF can move the entry of a PF macvlan
  address or of another VF's extra filter the same way. The PF can also move the entry of a VF filter when it adds
  that address to its unicast list." ("can", as in patch 2.)
- Cover letter, "an address that the other VF filters on" could be read as including the other VF's own MAC: fixed,
  "A guest can take the entry of an extra MAC filter of another VF the same way. The MAC addresses of the VFs
  themselves have entries that these requests don't touch." igb_set_vf_mac() writes a VF's own MAC to entry
  `rar_entry_count - (vf + 1)`, and igb_add_mac_filter_flags() searches only the first
  `rar_entry_count - vfs_allocated_count` entries. The one-kernel test shows it in its section "not changed: an address
  another function uses as its own MAC": after vf0 asked for a filter with the MAC of vf1, vf1 still got 3/3 frames for
  its MAC, at the base and with the series (an INFO line, not a CHECK).
- REPORT.txt prerequisites in one sentence, and the peer NIC: fixed. The tools and the devices are two sentences, and
  "Both scripts take the first network device that virtio_net drives as that second NIC, so other hardware needs that
  line changed." (igb_vf_filter_test.py and igb_vf_guest_test.py pick the peer from /sys/class/net/*/device/driver.)
- Temporary section, "If there is none, delete both words" would leave references to an unlinked page: resolved by
  the fix for GPT 6.3 Astra's point; the section now says not to send either mail without the link.
- Choice: agreed, kept.

## Gemini 4 Carbon

No blocking and no non-blocking point; "ready". Its choice (B2, two patches, the private report with
security@kernel.org in Cc) is kept.

## Next

Round 11 judges the texts with the changes above. The code is unchanged (tree b4085f3dfdf8).
