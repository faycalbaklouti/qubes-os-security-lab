BLOCKING: none

NON-BLOCKING:
- reply.md repeats the change before it asks the question. The whole first paragraph restates the commit message and the PR body. D5.2 says a revision reply is one or two sentences about what changed, with nothing the diff already shows. Merged reply norm: median 13 words (prose/PRS.md section 1, item 6). | Replace the first paragraph with one sentence: "No-hostonly images now build the devices file at boot from the `rd.luks.uuid=` and `rd.luks.name=` options, so the installer and GRUB stay as they are."
- W7: "that" and "that limit" point at the wrong thing in reply.md and pr-body-visible.md. The question comes right after the no-LUKS sentence, so "Is that acceptable" reads as a question about unencrypted installs. The writer means the PV limit. An explicit PV option would answer both limits, so ask about both. | "Are these two limits acceptable for the signed UKI, or do you want an explicit option that lists the PVs?"
- The question is asked twice: once in the edited PR body and once in the reply. AGENTS.md rule 4 says nothing is posted twice. A body edit sends him no notification, but the comment does. | Ask the question only in reply.md. In the body keep the limitation sentence and drop the "Open question for the maintainer: ..." sentence. If the body keeps a question, use T4 and W10 and ask him directly: "Is that acceptable for the signed UKI, or should an explicit option list the PVs?" Don't open with the label and don't call him "the maintainer".
- The notices sentence in pr-body-visible.md is hard to follow. The two items aren't parallel (S7), and the sentence nests clauses (S6, S11): "about the `lvm.conf` filter, which it now ignores, and with the hook about a PVID that the devices file doesn't list". It also makes three visible limitation sentences, and D6 row 5 allows one. | Move it to the proof README. If it stays, use: "LVM also prints two notices that don't stop the boot: it ignores the `lvm.conf` filter, and in no-hostonly images the devices file lists no PVID."
- The PR title and placeholder are still unfinished. The live title is still "dracut: include the LVM devices file in hostonly initramfs [sec:mid]", and the body still has `<PROOF_URL>`. | Set the title to "dracut: use an LVM devices file in the initramfs [sec:mid]" (C5.1, D6 row 11) and fill in the proof permalink before the push.
- Code and commit message: no change needed. These choices match the repository and dracut, and the maintainers would agree with them:
  - the build-time `if [[ $hostonly ]]` split;
  - `inst_multiple -H -o`, which is dracut's own optional-host-file call (guide section 2, #85);
  - the hook shape copies `qubes-pciback.sh` (`#!/bin/bash --`, the `getargs` fallback, `info`, `inst_hook cmdline`);
  - no licence header, since no file under `dracut/` has one;
  - no Makefile or spec change, because the spec packages the module with a wildcard;
  - `dracut:` prefix, lowercase subject, the limitation stated as a consequence with "will" (S4), and `Fixes` last.

CHOICE: (a), the revision pushed now with the question in reply.md.
- Nothing can merge before he answers. marmarek is the assignee and merged all 162 PRs in the dataset himself (guide section 5).
- His comment on #255 names the mechanism only as a guess ("I guess that means providing list of devices for LVM via cmdline"). The revision does that with the options the installer already writes. C6.3 says the revision holds what was asked, and anything else goes to the maintainer as a question. The PV limit is exactly that question.
- ben's steer (AGENTS.md 7d): "sometimes an issue is better explained with a PR". A 16-line hook shows him what he'd decide on better than a description does.
- This repository merges changes that state a remaining limit. marmarek's own [#174](https://github.com/QubesOS/qubes-core-admin-linux/pull/174) says "It's not perfect - there is still a window where another apt-get instance can start" (guide section 6).
- (b) would leave the PR on 696df560, which he called "a temporary solution", and ask him to choose a design from a prose description. C6.2 says to push one considered revision once it's ready.
- (c) adds an option nothing in Qubes writes, which is machinery without a caller (C3.2). It's a design he didn't ask for, and guide section 7 lists a maintainer proposing a different design as a rejection signal ([#254](https://github.com/QubesOS/qubes-core-admin-linux/pull/254), [#255](https://github.com/QubesOS/qubes-core-admin-linux/pull/255)). It's also "not a place for that" ([#85](https://github.com/QubesOS/qubes-core-admin-linux/pull/85)).
- GPT 6.3 Astra's concern is fair: guide section 7 says not to break no-hostonly or UKI setups ([#161](https://github.com/QubesOS/qubes-core-admin-linux/pull/161), [#191](https://github.com/QubesOS/qubes-core-admin-linux/pull/191), [#193](https://github.com/QubesOS/qubes-core-admin-linux/pull/193)). That break happens only on merge, which he controls. It's stated in the commit message ("dom0 will no longer boot if its root LV needs any other PV") and put to him as a direct question, so the revision isn't presented as settled.

Trade-offs, and the side the maintainers would take:
- **Device list from the LUKS options vs an explicit PV option:** the LUKS options. No new machinery, and the signed UKI is protected after a rebuild alone. The explicit option goes to him as the question.
- **Fail closed for a mixed VG in a no-hostonly image:** acceptable for a security fix, but it's his decision. He gets it as a direct question.
- **Push now vs hold:** push now, because he merges every PR himself.

VERDICT: ready after the non-blocking changes
