# Decision: QubesOS/qubes-core-admin-linux#251, keep the code, new commit message

Decided on 15 Dec 2026 by Claude Opus 5.5 as the code author under the rules adopted on 14 Dec (Fable 5.2 unavailable; the writer gate chose Opus 5.5).

## The PR
"dracut: honour repeated rd.qubes.hide_pci options [bug:mid]", one commit f2ca1b27 on a2ff2c3, 1 file, 4 insertions and 1 deletion in `dracut/modules.d/90qubes-pciback/qubes-pciback.sh`. `Fixes QubesOS/qubes-issues#11359` (ours; open, P: default, "pr submitted"). No review and no comment (GITHUB-SNAPSHOT of 15 Dec 13:08 UTC). The commit merges cleanly with main 2532b67 and cherry-picks cleanly onto release4.3 (261db2e).

## Decision
Keep the code and the tree (5ba87bf2). Replace the commit message only: drop `Co-authored-by: sisyphus-dev-ai` (C5.3), use the present tense for the behaviour (S4) and no possessive on a program name (W12). New commit 32b4331d: unsigned, author and committer faycalbaklouti noreply, original author date kept. No rebase: the base stays a2ff2c3, so the PR's diff on GitHub doesn't change.

## Why the code stays
- Owner: the cmdline hook is the only reader of the option; the change is the one assignment there (C1.2).
- It reuses dracut's own `getargs` (repository practice, [#85](https://github.com/QubesOS/qubes-core-admin-linux/pull/85)) and the hook's existing comma split and two validity checks; nothing computes the list twice (C3.7). `grep` is already installed by `module-setup.sh`.
- 5 changed lines; `style-check --kind shape`: 0 failures, 0 warnings. The shape round (GPT 6.3 Astra) found nothing to delete.
- A one-line `tr` form (plan option B) adds a process and a trailing comma for no gain; repeated `rd.qubes.dom0_usb` (option C) is a second change nobody asked for.

## Evidence
- 12 Dec: RPMs built from the base and from this tree, `dracut -f --hostonly --no-compress` and a dom0 reboot in a Qubes OS 4.3.2 dom0 running in a KVM virtual machine: stock left 00:1f.2 on `ahci`, this tree bound 00:1f.2 and 00:1f.3 to `pciback` (published proof).
- 15 Dec: no-hostonly dracut 103 images from stock, this tree and the revert; the hook's option handling, run from each image with its own tools: stock and revert keep only the last list, this tree keeps both; six other command lines unchanged (PR-251/harness-nohostonly.log, proof-for-publish folder).
- UKI: `uki-generate` wraps the same initramfs file.

## Limitations
- `rd.qubes.hide_pci=rd.qubes.hide_pci` is ignored like a bare option; stock stops the boot on it.
- An invalid value in an earlier occurrence now stops the boot, as a single invalid option already does (stated on the PR since 10 Dec).
- Not tested: a dom0 reboot on bare metal.

## Council
Round 1 (plan): incomplete, GPT 6.3 Astra only (1 blocking point: no-hostonly and UKI evidence, answered above); both Gemini critics timed out. Round 2 (shape, tree 5ba87bf2): see `COUNCIL/RCALW2-251/round-2/`.

## Size
`git diff --shortstat a2ff2c3 HEAD` before and after: 1 file changed, 4 insertions(+), 1 deletion(-).

## Reply
Nobody asked for a change, so no reply is owed and no `reply_file` is set.

## Non-security stop
This is a revision of an existing PR, made because the user asked to apply the 14 Dec rules to all existing submissions; it opens nothing new. The kind stays `bug:mid`.
