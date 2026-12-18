# Page 28, round 2 (prose): responses (author Claude Opus 5.5)

The cut pass and the reader test were done by GPT 6.3 Astra. Every cut is answered below. Cuts were applied to the page with the round's own wording unless marked otherwise.

## Cuts

0. Rejected: DELETE "A process with access to `/dev/xen/*` can trigger them only in its own domain, dom0 or a qube. On Qubes OS only members of group `qubes` ...". The lead must say who can trigger the bugs and what to do; these two sentences do that.
1. Rejected: DELETE ": they corrupt kernel memory". The clause is the reason the bugs are still worth fixing, which the brief asks for.
2. Accepted: DELETE ", where `/dev/xen/{gntalloc,gntdev,evtchn,privcmd}` are `0660 root:qubes`".
3. Rejected: DELETE "The eighth is an upstream bug in code that Qubes builds without.". The paragraph accounts for all eight bugs: seven confirmed in the live kernel, the eighth in code Qubes builds without.
4. Accepted: DELETE ", for a local PV dom0 only".
5. Rejected: DELETE "`kdata.num` is a 64-bit `__u64`, not 32-bit.". A recorded correction by the hostile verifier; the sentence now says again who made it.
6. Accepted: DELETE "No privilege escalation on a default installation is claimed, because `%qubes` already has `NOPASSWD: ALL`.".
7. Accepted: DELETE " (`v-w2-linux`)".
8. Accepted: DELETE "The `/dev/xen/*` device nodes are reachable only by local `root` or `qubes` processes in the same domain.".
9. Rejected: DELETE "On 12 December 2026 the upstream note was corrected: `#11331` was split as a maintainer asked, and its policy-handler part became `#11399`.". Dated corrections stay visible on every page of this folder.
10. Accepted: DELETE "It fixes the two `qrexec-daemon` bugs. Two of the four kernel fixes went to the Linux Xen maintainers instead, and two were not sent, as ...".
11. Rejected: DELETE "The hostile verifier was `v-w2-linux`.". The review records name the verifier.

## Reader

This round ran on Gemini 4 Neon (cut pass and reader), whose replacements are never applied; only its deletions were considered. The reader restated the lead and found no gap.
