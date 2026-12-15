# Round 12 (mail): responses

Round 12 judged the series, cover letter and report as revised for every point of round 11 (artifacts of 15 Dec 12:04Z,
sha256 in `r12-artifacts.sha256`, kept byte for byte in the inputs). Author: Claude Opus 5.5 (anthropic and
ai-gateway-anthropic routes), as refusal fallback for Claude Fable. RESULT: clean (3 valid critiques, 0 blocking
points): GPT 6.3 Astra "ready after the non-blocking changes", Gemini 4 Neon and Gemini 4 Carbon "ready", both with no
point at all. council.py ran these three critics; no Claude slot ran in this round.

The frame of this round said that the texts change after it only for a factual error. Two of GPT 6.3 Astra's points
are errors in REPORT.txt and are fixed below; round 13 judges the report with these two changes. The other two points
are wording, accurate in context, and are answered but not applied. The cover letter and both patches are not changed:
they are the round-12 files byte for byte. The code is unchanged (tree b4085f3dfdf89999fdbc2fb1269a233d0e1f235a).

## GPT 6.3 Astra

- REPORT.txt, "The security impact is limited to hosts that pass VFs through to guests they don't trust": accepted as
  a factual error. "Limited to" states as a fact what the tests didn't establish; the tests showed one configuration.
  (Our own unverified reasoning: a VF netdev given to an untrusted container could send the same requests through a
  macvlan. Not tested, so the report claims nothing about it either way.) Fixed with the critic's wording: "The tests
  showed the security impact on a host that passed a VF through to an untrusted guest."
- REPORT.txt workaround, the order of the steps: accepted as a factual error. igb_enable_sriov() allocates zeroed VF
  data and igb_vf_configure() writes an all-zero MAC and sets `trusted = false` (igb_main.c:7432-7446 after the
  series), so creating the VFs again after setting their MACs removes the host-set MACs and the workaround with them.
  Fixed: "Before the VFs are given to guests, create them again if they already exist: write 0, then the number of
  VFs, to sriov_numvfs. That removes the filters that the VFs added, and in the test it also gave the PF its entry
  back. New VFs start with no MAC set and with trust off." Then "Then set a MAC for each VF on the host and leave trust
  off:" and the command. The test claim is from results/base.txt: at the end of the first owner section register 0
  points to vf0 (`[0]=52:54:00:12:34:56->vf0`), and after fresh_vfs() writes 0 and then 2 to sriov_numvfs it points
  to the PF again (`[0]=52:54:00:12:34:56->pf`).
- Cover letter, question 2, "Rejecting them would fail the filter requests of the second VF in a bond that gives
  every VF the same unicast list, and a VF can take the address as its own MAC anyway": not applied (wording). The
  sentence is accurate in context: the question is about VFs that may request filters, a trusted VF or one whose MAC
  the host hasn't set, and those are exactly the VFs that may choose their own MAC (results, section "not changed":
  "vf0 own MAC set to the PF address pf=3/3 vf0=3/3").
- Patch 2, "When no entry is free, the request fails with -ENOSPC, as for any new address": not applied (wording). The
  sentence follows "Each pool then gets its own entry for an address that another pool uses", so the request it means
  needs an entry of its own, which is what "as for any new address" says. A request for an address that the same pool
  already holds reuses that entry, as the critic notes; that case is not a new address and is not changed by the patch.
- Patch structure and ownership, verification, mail structure: agreed, kept.
- Choice (B2, two patches): kept.

## Gemini 4 Neon

No blocking and no non-blocking point; "ready". Its choice (B2, two patches, the private report with
security@kernel.org in Cc) is kept.

## Gemini 4 Carbon

No blocking and no non-blocking point; "ready". Its choice is kept.

## Next

Round 13 judges the four files again: the cover letter and both patches exactly as in round 12, REPORT.txt with the
two changes above. It is the closing round.
