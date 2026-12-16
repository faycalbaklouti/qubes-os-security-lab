# Decision: QubesOS/qubes-core-admin-linux#255, keep the code, new body (`pr-keep`)

Decided on 16 Dec 2026 by Claude Opus 5.5 (the writer gate's model at the lane's start), under the standards of 15 Dec.

## The PR as read
`dracut: use an LVM devices file in the initramfs [sec:mid]`, head `42fdf2290ee53cc8126efc3ffda606bdc76ee4ff`, one commit on `f2120f69f8fa`, tree `f35a6e23e7554513029fef6bdf44459b9eaecf7e`, 2 files, 32 insertions (GITHUB-SNAPSHOT of 16 Dec 03:03 UTC; the same head in a fresh fetch of `pull/255/head`). marmarek, 13 Dec 20:45 UTC: "This might work as a temporary solution, but for the signed UKI build the no-hostonly mode should also be fully functional. I guess that means providing list of devices for LVM via cmdline." Our reply, 15 Dec 11:09 UTC, described the no-hostonly hook and asked whether the LUKS devices are enough or the hook should also read an explicit list. No comment by a person since; no review. `Fixes QubesOS/qubes-issues#11407` (ours, `[sec:mid]`).

## Decision
Keep the code and the commit. Replace the body only.

## Why the code stays
- Author: Claude Fable 5.2, lane REV-255-FABLE, attempt 1 (14 Dec). Checked in its transcript on aws2 (`/srv/lanes/REV-255-FABLE/attempt-1/out.jsonl`): 257 assistant messages by claude-fable-5-2 and 1 by gemini-4-neon, which wrote nothing; every write and edit of `qubes-lvm-devices.sh` and of the hostonly branch in `module-setup.sh` is a claude-fable-5-2 tool call. The first version of the PR (696df560, by Gemini 4 Carbon) was replaced as a whole by that commit.
- Owner: `module-setup.sh` of the `90qubes-udev` module picks the path per image kind, and the cmdline hook owns the devices file in no-hostonly images. No second place computes the same thing (shape round 2: "No duplicate computation"). It reuses dracut's `inst_multiple -H -o`, `inst_hook` and `getargs`, and LVM's own devices-file format.
- The design answers marmarek's request with the LUKS options that are already on the command line. Whether an explicit device list is wanted on top is his open question; changing the code before he answers would be guessing his design (qubes-code-quality C6.3).
- Packaging needs no change: the spec copies `dracut/modules.d/*` and lists `%{_dracutmoddir}/90qubes-udev/*` (spec.in lines 147 and 310). No dracut script in this repository has a GPL header (the five `.sh` files under `dracut/modules.d`), so the new hook matches its neighbours.
- Size: 32 added lines, 18 of them code (style-check shape: WARN size, 32 changed non-test lines). Reason: two image kinds need two paths, and the hook is the smallest way to give a no-hostonly initramfs a devices file; the 14 Dec council chose it over an option-based design of 87 more lines.

## Commits and tests
One fix commit. The repository has unit tests only for `vmupdate/` (guide, section 3), so there is no test commit to split out; dracut changes are tested on a real dom0. The repository's CI commands pass on this tree (published `logs/checks/30-ci-checks.txt`: black, pylint 10.00/10, mypy, 45 passed).

## Proof
Unchanged tree, so no new end-to-end run: the boots of 14 Dec ran packages built from this commit (`patch/` in the proof folder, tree `f35a6e23`), published at https://github.com/faycalbaklouti/qubes-os-security-lab/blob/da82577fa12362fecd5dca24744dbca2d5114b70/proofs/QubesOS__qubes-core-admin-linux__255-no-hostonly/README.md (18 of 18 dom0 boots and 26 of 26 direct boots as expected, the mixed-VG limitation among them).

## Shape round
Council `RESUBMIT-V3-core-admin-linux-2-PR-255` round 2 (`--kind shape`, critic GPT 6.3 Astra, another family than the code's author): ship, 0 blocking points, tree `f35a6e23e7554513029fef6bdf44459b9eaecf7e`. Its one optional cut (the hook's `info` line) is kept, with the reason in round-2/RESPONSES.md.

## Size before and after
`git diff --shortstat f2120f6 42fdf229`: 2 files changed, 32 insertions(+), before and after.

## Reply
None. marmarek's comment was answered on 15 Dec, and his answer to our question is still open; a second comment would be a bump.

## Kind
`[sec:mid]`, as QubesOS/qubes-issues#11407: a malicious qube that can write to a second internal disk crosses into dom0 at the next boot; not a default setup; shown on Qubes OS 4.3.2 with the disk prepared on the KVM host. Checked against the four grounds in PLAN.md by Claude Opus 5.5; GPT 6.3 Astra agreed in plan round 1.
