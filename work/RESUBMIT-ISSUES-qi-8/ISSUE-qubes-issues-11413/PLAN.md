# Plan: new body for QubesOS/qubes-issues#11413

Author: anthropic/claude-fable-5-2. Facts and their placement: FACTS.md. The body as it is now: current-body.md (586 visible words, four folds of about 12 KB, lab qube names, no model line; the grounds are split between the summary and a later paragraph).

## Problem

This issue has no fix PR, so it has to carry the explanation itself, but it should do so in the size of an issue: what breaks, the steps, the workaround, one pointer to a fix, and the trace that proves it. Its tag is `[sec:low]` while the text says that only a denial of service was shown.

## Decisions and options

D1, the kind tag. The brief allows a title change only where the kind review confirmed one; that review did not cover this issue.
- a (proposed): keep `[sec:low]` and state the grounds in the project's own terms: dom0's LVM reads volume-group metadata that a qube controls, which is setup (a) of QSB-078 on a fresh R4.3 install; say plainly that the run shows only the blocked pool and that the worse outcome QSB-078 names (imitating other qubes' disks) was not tested.
- b: retag `[bug:low]` with a `DoS:` title, since only a denial of service was demonstrated (qubes-description-quality D4.2).
- Trade-off: b follows the general rule for denial of service; a follows how the project classified this very exposure. With a, a reader must not come away thinking more than a denial of service was shown.

D2, the Brief summary. Attacker as subject and the effect first (a compromised qube can stop dom0 from using the new pool), then why dom0 reads the qube's volume, the QSB-078 link, the precondition (Btrfs install, LVM pool added later, the qube must know or guess the volume group's name), and what was shown. Alternative: mechanism first, as now.

D3, the folds.
- a: four folds as now.
- b (proposed): two folds, the failing run (start, resize and create fail, start works again when the qube stops) and the repair with `lvmdevices --adddev`; the control runs stay behind the record link, whose README has one row and one log per run.
- c: one fold (the repair run, which also shows the failure once).
- Trade-off: the issue makes two live claims, the failure and the workaround, and users will run the workaround; the controls decide nothing for a maintainer.

D4, lab names in the folds. `work` (the qube in the new pool) and `untrusted` (the qube on the Btrfs pool) replace the lab qube names; the test's own marker lines and the volume group and device names it created stay as logged; the header line that carries a lane ID is left out. Each fold's summary says so.

D5, the fix pointer. Two or three sentences marked as a suggestion: qubes-dist-upgrade already leaves an empty devices file on upgraded systems without volume groups; "I think the installer could do the same"; only that state was tested, not an installer change. Alternative: leave the fix to the maintainers and say nothing.

D6, Expected. The observable (qubes in the second pool keep starting) with the design rule and its source: QubesOS/qubes-issues#9421, "LVM doesn't look at other devices at all".

D7, QubesOS/qubes-dist-upgrade#26 (the related problem on upgraded systems): one sentence, because the same maintainer handles both. Alternative: leave it out.

D8, wording of the test place: "in a KVM VM", not "nested lab" (the checker fails that phrase outside timing claims).

D9, model line: finding by unknown, verification by Claude Fable 5.2 and Gemini 4 Neon, review by Claude Opus 5.5 plus the critics whose critiques of this text were valid, text by Claude Fable 5.2. Part of the earlier body was written by Gemini 4 Neon, so the visible text is written again from FACTS.md, not edited.

## Which options the maintainers would prefer

- D1. For a: the Qubes security team issued QSB-078 for this exposure and described its impact as "may prevent many management actions on qubes from being performed, including creating, removing, starting, and resizing", plus the parser exposure (https://github.com/QubesOS/qubes-secpack/blob/main/QSBs/qsb-078-2022.txt). Maintainers do put `security` on denial-of-service issues: "domU should not be able to starve dom0 out of memory" (https://github.com/QubesOS/qubes-issues/issues/10473). For b: "we do *not* classify mere denial-of-service (DoS) attacks as affecting the *security* of Qubes OS" (https://www.qubes-os.org/security/xsa/), written for the XSA tracker; andrewdavidwong triaged this issue without a `security` label. I take a, because QSB-078 is the maintainers' own ruling on the same misconfiguration; the tag only claims what the grounds sentence says.
- D2. The QSB form and https://github.com/QubesOS/qubes-issues/issues/11250 (the effect in the first sentence).
- D3 b, D5. Issues fixed within 30 days are short and carry a runnable reproduction with the verbatim error (https://github.com/QubesOS/qubes-issues/issues/10819 gives trigger, steps, the decisive line and a workaround). ben-grande: "reading descriptions feels like a burden, due to repetitiveness" (https://github.com/QubesOS/qubes-core-admin/pull/905).
- D6. marmarek on an Expected without a source: "Is it really? ... I'd say currently it works as intended." (https://github.com/QubesOS/qubes-issues/issues/11414#issuecomment-7696352602).
- D4, D7: no maintainer statement found; questions for the council.

## Choice

Recorded 14 Dec 2026 by anthropic/claude-opus-5-5, which writes the text after anthropic/claude-fable-5-2 declined this turn. Every critic point is answered in council round-1/RESPONSES.md.

- D1 a: `[sec:low]` stays (CONSTRAINTS.md 1). Brief summary gives the grounds QSB-078 uses: LVM in dom0 reads metadata a qube writes, and pool management fails. It says only the blocked pool was shown, and that the disk imitation was not tested. GPT's objection to the tag goes to the kind review (SUMMARY.md).
- D2: attacker and effect first, then the metadata sentence with the QSB-078 link, then the preconditions (Btrfs install, not the default; a volume group visible during `pvcreate`; the name of the new volume group), then what was shown and the limit.
- D3 b: two folds, the failing run and the repair. Other cases are one sentence each and point to the record table.
- D4: `lvm-test` and `btrfs-test`. The run-ID header is removed, and the fold summaries say names were shortened.
- D5: one marked suggestion ("I think"), the dist-upgrade precedent, and "I didn't build or test an installer change."
- D6: Expected sourced from QSB-078 and QubesOS/qubes-issues#9421, covering start, create and resize.
- D7: one related line.
- D8: "in a KVM VM"; the release line shows dom0 as installed from the ISO with the lvm2 version.
- D9: the earlier reviewer plus every council critic with state `ok`. Text by Claude Fable 5.2 (plan and first draft) and Claude Opus 5.5 (this text).
