# PLAN: rework of QubesOS/qubes-antievilmaid#50 (code and text)

Problem. With Anti Evil Maid installed on R4.4 (GRUB 2.12), every `grub2-mkconfig` run, including the ones in
kernel and Xen updates, prints GRUB deprecation warnings (30 per run with two kernels). They come from
`etc/grub.d/19_linux_xen_tboot`, which picks each Xen file and kernel with `version_find_latest`. GRUB 2.14
removed that helper and the two it calls, so the script will then make `grub2-mkconfig` fail.

Why a rework. PR #50 (one commit, +10 -8, no reviews) was written in a lane whose transcript can't be read, so
the code is written again in this session. The body breaks the 15 Dec rules: about 60 KB of complete logs in the
folds (rule: decisive lines only), testing narrated in visible text, and the old `Models used:` disclosure.

## Code options

A. Keep the posted design: sort both lists once before the loop with
   `tr ' ' '\n' | sed (marker) | version_sort | tac | sed (unmark)`, loop with `for`, as GRUB's `20_linux_xen`
   does since 32d97497. Markers `.~2` on every name and `.~1` for `.old`, so a `.old` file follows its
   counterpart and `sort -V` still ignores `.gz`/`.config`. `tac` because GRUB 2.06's `version_sort` drops `-r`.
   Two inline pipelines, one per list, as upstream. Tree identical to the proven one.
B. A as above, but one small function for the shared pipeline. One place instead of two, but the code no longer
   matches `20_linux_xen`, and the tree changes, so the end-to-end proof must be redone (the KVM hosts used for it
   don't answer now).
C. Replace only the two calls with `version_sort | tail -n 1` inside the existing loops. Fewer lines changed, but
   it keeps the quadratic re-scan and the `grep -vx` list shrinking that upstream removed, and still needs the
   `.old` marker.

Maintainers' preference: the guide says reviewers want the fix in the tool that has the bug and the smallest
change. The file is a copy of GRUB's template, so following upstream's own fix shape (A) makes it reviewable
against 20_linux_xen. The earlier council (BEN-11415-FIX rounds 2-4: GPT for a helper, Gemini Neon and Carbon and
Opus for inline) ended with inline and a clean shape round. Choice: A.

## Commit (one commit; the repository has no tests, so there is no test commit)

    Stop using deprecated GRUB version_find_latest

    19_linux_xen_tboot picks each Xen file and each kernel with
    version_find_latest. GRUB 2.12 deprecated it and the two helpers it
    calls, and each of them warns on every call, so kernel and Xen updates
    on R4.4 print dozens of warnings when Anti Evil Maid is installed.
    GRUB 2.14 removed them (04d2a50f), so grub2-mkconfig will fail there.

    Sort both lists once with version_sort and loop over the result, as
    20_linux_xen does since GRUB commit 32d97497. Upstream marks names with
    ' 1' and ' 2' so that a .old file follows its counterpart. A space
    stops sort -V from ignoring the .gz and .config suffixes, so use '.~1'
    and '.~2' instead. Upstream also sorts with version_sort -r, which
    GRUB 2.06 ignores, so reverse with tac.

    For the file names Qubes packages install, the order doesn't change.

    Fixes QubesOS/qubes-issues#11415

## Text

- Visible: what users see (warnings during updates on R4.4 with AEM), the cause (this script, not linux-pvgrub2
  as the issue title says), what the change does in behaviour terms, the 2.14 consequence. Reuse the commit body
  where it reads well. No testing narration.
- Bold Testing and verification fold, 3-5 sentences: built the RPM with the spec and installed it with dnf on
  R4.4 and R4.3 in VMs; 30 warnings before, 0 after, 30 again after going back; grub.cfg byte-identical for the
  installed /boot and six layouts on both releases; with the three helpers deleted from the 2.12 library, exit
  127 before and exit 0 after; not tested: an AEM boot on TPM and TXT hardware. Proof link.
- Two plain folds with decisive lines only: R4.4 warning counts before/after, and the layout comparison.
- Trailer: `Fixes QubesOS/qubes-issues#11415`, then the one disclosure sentence.
- Kind `[bug:low]` unchanged: warning noise on a development release, nothing breaks today.

Must keep working (from the proof, tree unchanged): default AEM entry = newest Xen and newest kernel; `.old` after
its counterpart; two Xen releases newest first; `~debug` files; GRUB 2.06 on R4.3; `set -e`; CI shellcheck.

## Choice after round 1 (GPT 6.3 Astra, 4 blocking points; answers in COUNCIL round-1/RESPONSES.md)

Option A stays: two inline pipelines as in GRUB's 20_linux_xen (Fedora 41 copy lines 250-251, same set -e), because
maintainers keep this script rebased on that template (c43309d "Rebase 19_linux_xen_tboot against current
20_linux_xen"). Tree 448417784ed0 unchanged. Accepted: the commit message and body now name the ordering
differences for names Qubes packages don't install (unversioned xen.gz, kernels under several prefixes), the
message is symptom-first, and the folds carry the decisive lines of the three states, the simulation and the
layout comparison.
