# Round 1 (plan) responses: RESUBMIT-V3-vmm-xen-2-PR-226

Author: Claude Opus 5.5. Critic: GPT 6.3 Astra (openai/gpt-6.3-astra), 5 blocking, 7 non-blocking.

## BLOCKING

1. "A's verification plan uses an older release tree; choose C, build and boot the revised release4.3 tree." Rejected, with the open scope stated. The tree that will be pushed (4e0ce031 on b65c59e) is exactly the tree that was built and booted. Option C would push a tree that nobody has built. The only difference between b65c59e and today's 60777e8 is the XSA-552 patches 0513/0514 (domain.c, x86 domain.c, x86_64/domain.c, asm/domain.h, public/vcpu.h) and the rel bump. They don't touch xen/common/domctl.c or patch 1011, and git merge-tree shows a clean merge. Qubes merges PRs with merge commits, and its CI builds and openQA-tests the merged result. A new build and boot was also not possible today: aws3 and aws4 don't answer ssh, e2e1 reports CAPACITY WAIT (private_labs 1/1, load 11/6), and a hypervisor swap on a standing shared dom0 needs a reboot while other lanes are running there (LOCK held on lab2, lab3, perf2bm, perf3bm and dom0 at 07:58Z). The proof README and the Testing fold both say the 4.19.6-9 merge wasn't built or booted. The judge note asks the orchestrator whether to run it later.
2. "The published evidence does not establish the December 15 results; both published pages name efc337f on 9a0e6ec; exhaustion used a minimal Linux dom0." Rejected as a misreading, with one fix. The critic read the 12 Dec tracker pages. The body will link a new proof folder, proof-for-publish/QubesOS__qubes-vmm-xen__226/, which replaces them. Its README names tree 4e0ce031 on b65c59e. Every trace header (traces/run-*-explicit.log and run-*-exhaust.log) names the Qubes OS 4.3.2 dom0 ("dom0 boot_id ... 6.18.64-1.qubes.fc41.x86_64"), the package and `rpm -V xen-hypervisor: clean`, so both triggers ran in the Qubes dom0, each on a fresh boot. The old minimal-dom0 runs are not used. Fix: PLAN.md now names this folder, and the body links only it.
3. "Pass criterion: any immediate error would pass." Accepted. PLAN.md now says: after the explicit trigger, -22 followed by a locked createdomain returning 0 and a destroydomain returning 0; after exhaustion, -12 followed by a locked createdomain returning -12 at once; the 20 s timeout marks the leak; qvm-start and the qube lifecycle are the normal-use check. The traces already show these distinct outcomes (run-after8-explicit: "-> 0 (d1)", "destroydomain(d1) -> 0"; run-after8fresh-exhaust: "-> -12 (d65535)").
4. "Separate trace folds per run." Accepted in part. FACTS.md now asks for two plain folds below the bold Testing fold: one for the unpatched rebuild (reverted) and one for the fixed build (after, with qvm-start and the lifecycle line as the normal-use check), each starting with its command. The shipped 4.19.6-7 runs stay on the proof page, since they show the same lines as the reverted rebuild. The brief caps the decisive lines ("at most the decisive verbatim lines"), so the folds don't grow further.
5. "Every creation attempt since boot uses one up, a failed one too" is wrong. Accepted. 1011 checks an explicit domid and exhaustion before `dom = rover++`, so those rejections use up no ID. The sentence is removed from the commit message, and FACTS.md says IDs run out after 32,751 allocations. Commit message only; the tree is unchanged (4e0ce031).

## NON-BLOCKING

1. Edit 1011 in place. Agreed, kept.
2. Keep the error codes, checks, logging, hunk count 25, diffstat and spacing. Agreed, kept.
3. release4.3 only, no spec or Arch change. Agreed, kept.
4. Lead the commit message with the symptom. Accepted: the body now opens with what hangs, then the mechanism.
5. Plainer mechanism sentence. Accepted in substance: "The early returns skip the release of domctl_lock and of the caller's hypercall_deadlock_mutex ..., and Xen keeps retrying later requests that need the lock."
6. T1, regenerate the body. Agreed, chosen.
7. Title [bug:low], Fixes line in the commit and PR, one-sentence disclosure. Agreed, kept.

Choice: A on b65c59e, T1 with the folds of point 4. git diff --shortstat b65c59e HEAD before and after this round: 1 file changed, 7 insertions(+), 4 deletions(-) (unchanged).
