# Council RESUBMIT-V3-ISSUES-qi-5-qubes-issues-11354, round 1 (prose, QubesOS/qubes-issues), author claude-opus-5-5

| critic | state | blocking points | verdict | time |
|---|---|---|---|---|
| cut body.md: openai/gpt-6.3-astra | 11 cuts applied, 0 not found | - | - | 34 s |
| reader body.md: openai/gpt-6.3-astra | ok | 0 | lead restated | 30 s |

RESULT: clean (0 open reader points)

Next step for the author: take each cut text as your text, restoring only a required fact a cut removed (the security grounds, a behaviour change, the one case a reviewer would assume was tested), and delete the sentences the reader quoted in answer 6 unless they hold such a fact; the AI disclosure sentence always stays. Done: the text is clean.

## body.md

Cut text: `/srv/lanes/council/RESUBMIT-V3-ISSUES-qi-5-qubes-issues-11354/round-1/cut-body.md` (11 cuts applied, 0 not found in the text).

### Cuts

- REPLACE "On R4.3, Xen can refuse to create a domain in two specific ways. After either one, every later toolstack call that needs the Xen domctl lock never returns." WITH "After either of two domain creation failures, every later toolstack call that needs Xen's domctl lock hangs."
- REPLACE "Creating and destroying domains both need that lock, so no qube can be started or stopped until reboot." WITH "Creating and destroying domains need that lock, so qubes can't start or stop until reboot."
- REPLACE "The first way is the 32,752nd domain creation since boot. Patch `1011-Always-allocate-domid-sequentially-and-do-not-reuse-.patch` allocates domain IDs sequentially and never reuses them. Every qube start, disposable and stubdomain uses one ID. The second way is a toolstack request with an explicit domain ID." WITH "Xen rejects the 32,752nd domain creation since boot or a toolstack request to create a domain with an explicit ID. Patch 1011 assigns IDs sequentially without reuse. Each qube start, disposable and stubdomain uses one ID."
- REPLACE "Use a test system, not one you use." WITH "Use a test system only."
- REPLACE "The failing create returns its error (-EINVAL for the explicit ID, -ENOMEM when IDs run out), and later domctls still work." WITH "Domain creation returns -EINVAL for an explicit ID or -ENOMEM when IDs run out. Later domctls still work."
- REPLACE "The error is returned, but the next domctl that takes the lock doesn't return within 20 s, while getdomaininfo (no lock) still works." WITH "Xen returns the error, but the next locked domctl doesn't return within 20 s. The lock-free getdomaininfo still works."
- REPLACE "Cause: in patch 1011 of qubes-vmm-xen release4.3, three error paths of the domain-create domctl return while they still hold `domctl_lock`. They should break out to the unlock instead." WITH "Cause: in qubes-vmm-xen release4.3 patch 1011, three domain-create error paths return with `domctl_lock` held instead of breaking out to unlock it."
- REPLACE "main (Xen 4.22) is not affected. The logic moved to `domid_alloc()`, and its failure is handled with `break`." WITH "main (Xen 4.22) is unaffected: the logic moved to `domid_alloc()`, whose failure triggers `break`."
- REPLACE "It changes only the 1011 patch file." WITH "Only patch 1011 changes."
- REPLACE "I ran both cases on the shipped `/boot/xen-4.19.6.gz` and on a source build of release4.3. Each ran in a throwaway QEMU/KVM guest with a minimal Linux dom0." WITH "I tested both cases on the shipped `/boot/xen-4.19.6.gz` and a release4.3 source build, each in a throwaway QEMU/KVM guest with a minimal Linux dom0."
- REPLACE "I also installed RPMs built from the PR in a Qubes OS 4.3.2 dom0 and ran the explicit-ID case there. A qube still started and ran afterwards." WITH "In Qubes OS 4.3.2 dom0, I installed RPMs built from the PR and ran the explicit-ID case. A qube then started and ran."

### Reader

1. Two domain creation errors leave Xen's `domctl_lock` held on Qubes OS R4.3. Once either occurs, users can't start or stop qubes until they reboot.

2. Users who exhaust the available domain IDs through repeated qube starts, disposables and stubdomains hit this after 32,752 domain creation attempts since boot. A toolstack request specifying an explicit domain ID also triggers it.

3. The linked PR changes patch 1011 so the three error paths release the lock before returning the error.

4. The existing cleanup path already releases the lock. Breaking out to it preserves the intended error returns and avoids leaving the lock held.

5. I'd check that all three error paths reach the unlock, that failed requests still return the expected errors, and that ordinary domain creation and destruction still work. I'd also ask whether the third error path was exercised, since the report describes two triggers.

6. I skimmed these sentences:
   - “Its `xenpub` include directory points to `xen/include/public`.”
   - “Written with AI assistance: AI models found the bug, wrote the fix, ran the tests and wrote this text, with no step done by hand.”

7. There is no “Testing and verification” fold. The visible testing paragraph already distinguishes the minimal dom0 tests from the Qubes OS test. I'd open “Decisive lines” to check the timeout and subsequent successful domctl calls before merging.
