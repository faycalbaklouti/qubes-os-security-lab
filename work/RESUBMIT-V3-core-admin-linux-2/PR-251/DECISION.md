# Decision: QubesOS/qubes-core-admin-linux#251, same code written again, new commit message (`pr-revision`)

Decided on 16 Dec 2026 by Claude Opus 5.5 (the writer gate's model at the lane's start), under the standards of 15 Dec.

## The PR as read
`dracut: honour repeated rd.qubes.hide_pci options [bug:mid]`, head `f2ca1b27a3ac0fc81cef2266375e9ea35d37e54f`, one commit on `a2ff2c3b2864`, tree `5ba87bf29a6b247b952da9ad8ce27f3449c25af9`, 1 file, 4 insertions and 1 deletion. No review, no comment (GITHUB-SNAPSHOT of 16 Dec 03:03 UTC). `Fixes QubesOS/qubes-issues#11359` (ours).

## Decision
Keep the behaviour and the tree. Replace the commit: new message, no tool trailer, the code written again in this session.

## Why
- The commit message carries `Co-authored-by: sisyphus-dev-ai` (style-check FAIL, qubes-code-quality C5.3).
- The code's recorded author is Claude Opus 5.5 in a workstation session of 10 Dec (`ses_da129a3ddffe`, attribution record), whose transcript is not on aws2, and the record says the diff may come from an earlier patch file. So it counts as unverified, and this lane wrote the four lines again with the edit tool (this session's transcript). The result is byte-identical to the PR head: tree `5ba87bf2` (`git rev-parse HEAD^{tree}`).
- Owner: the cmdline hook `qubes-pciback.sh` is the only reader of the option; the change is its one `manual_pcidevs=` assignment. It uses dracut's `getargs`, the hook's comma split and its two existing checks, and `grep`, which `module-setup.sh` already installs. C3.7: the option is read in 1 place on the base and 1 on the head.
- No rebase: `git diff a2ff2c3 3cddca7 -- dracut/` is empty and the PR is mergeable.

## The commit
`d6baf43a8091940f71b701452f4d2595e97720b6` on `a2ff2c3b286439df7f7efa8808dfd749f6ce86a0`, tree `5ba87bf29a6b247b952da9ad8ce27f3449c25af9`, author and committer `faycalbaklouti <133955468+faycalbaklouti@users.noreply.github.com>`, unsigned, no trailer. The message now also says what changes besides the fix: earlier values go through the existing checks, and the value `rd.qubes.hide_pci` is skipped like an occurrence without a value, because dracut's `getargs` prints the option name for both (council round 1, point 1). style-check commit-msg: 0 failures, 0 warnings; shape: 0 failures, 0 warnings.

## Tests
The repository has no unit tests for dracut hooks (guide, section 3), so there is no test commit. Evidence:
- 12 Dec, dom0 reboot: RPMs from the base and from `f2ca1b27` (tree `5ba87bf2`, the same code) in dom0 of Qubes OS 4.3.2 in a KVM virtual machine, hostonly initramfs rebuilt, two `rd.qubes.hide_pci=` options: stock left `00:1f.2` on `ahci`, the change bound `00:1f.2` and `00:1f.3` to `pciback` (published logs at `c65497103`).
- 16 Dec, this lane: the hook's option handling from no-hostonly initramfs images built by dracut 103-4.fc41 from stock, this commit's tree and the revert, ten command lines, in a throwaway container (`podman run --rm`) on aws2. Stock and revert keep only the last list; this tree keeps every list, an invalid earlier value now reaches the check (`WARN DIE`), and the literal value `rd.qubes.hide_pci` is skipped. The getarg/getargs probe shows the two forms can't be told apart with dracut's helper. Hook file sha256 prefix in the run: `f19ca0b302f455ac` (this tree), `8d9edf9fad555e28` (stock and revert).
- shellcheck: the same single note (SC1091, info) on base and head. `bash -n` passes.
- Not run: a dom0 reboot on bare metal, and a boot of a no-hostonly image.

## Proof
New page: `proof-for-publish/QubesOS__qubes-core-admin-linux__251-repeated-hide-pci/` (README.md by Claude Opus 5.5, harness.sh, harness.log), which quotes the decisive lines of the 12 Dec logs and links them.

## Council
`RESUBMIT-V3-core-admin-linux-2-PR-251`: round 1 plan, 4 blocking points, answered (new harness run, commit message); round 2 patch, clean, two wording points taken; round 3 shape, ship, tree `5ba87bf29a6b247b952da9ad8ce27f3449c25af9`. Critic GPT 6.3 Astra in every round.

## Size before and after
`git diff --shortstat a2ff2c3`: 1 file changed, 4 insertions(+), 1 deletion(-), before (f2ca1b27) and after (d6baf43a).

## Reply
None: nobody asked for a change.

## Kind
`[bug:mid]`, as QubesOS/qubes-issues#11359: a setting fails silently; no attacker crosses a boundary. Checked by Claude Opus 5.5 (PLAN.md) and GPT 6.3 Astra (plan round 1).
