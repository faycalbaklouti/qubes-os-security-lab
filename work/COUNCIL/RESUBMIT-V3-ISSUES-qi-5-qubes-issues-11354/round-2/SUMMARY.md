# Council RESUBMIT-V3-ISSUES-qi-5-qubes-issues-11354, round 2 (prose, QubesOS/qubes-issues), author claude-opus-5-5

| critic | state | blocking points | verdict | time |
|---|---|---|---|---|
| cut body.md: openai/gpt-6.3-astra | 9 cuts applied, 0 not found | - | - | 154 s |
| reader body.md: openai/gpt-6.3-astra | ok | 0 | lead restated | 35 s |

RESULT: clean (0 open reader points)

Next step for the author: take each cut text as your text, restoring only a required fact a cut removed (the security grounds, a behaviour change, the one case a reviewer would assume was tested), and delete the sentences the reader quoted in answer 6 unless they hold such a fact; the AI disclosure sentence always stays. Done: the text is clean.

## body.md

Cut text: `/srv/lanes/council/RESUBMIT-V3-ISSUES-qi-5-qubes-issues-11354/round-2/cut-body.md` (9 cuts applied, 0 not found in the text).

### Cuts

- REPLACE "Creating and destroying domains need that lock, so qubes can't start or stop until reboot." WITH "Qubes can't start or stop until reboot."
- REPLACE "Xen rejects the 32,752nd domain creation since boot or a toolstack request to create a domain with an explicit ID." WITH "Xen rejects the 32,752nd domain creation since boot or any creation request with an explicit ID."
- REPLACE "On a system running xen-hypervisor-4.19.6-7.fc41, build" WITH "Build"
- REPLACE "In dom0, as root, run" WITH "As root in dom0, run"
- DELETE "A reboot clears it."
- REPLACE "three domain-create error paths return with `domctl_lock` held instead of breaking out to unlock it." WITH "three domain-create error paths return without releasing `domctl_lock`."
- REPLACE "Fix: QubesOS/qubes-vmm-xen#226. Only patch 1011 changes." WITH "Fix: QubesOS/qubes-vmm-xen#226 (patch 1011 only)."
- REPLACE "With the PR's patch, both cases return the error and the next locked domctl completes." WITH "With the fix, both cases return the error and the next locked domctl completes."
- REPLACE "In Qubes OS 4.3.2 dom0, I installed RPMs built from the PR and ran the explicit-ID case. A qube then started and ran." WITH "In Qubes OS 4.3.2 dom0 with RPMs built from the PR, a qube started and ran after the explicit-ID test."

### Reader

1. Qubes OS 4.3 has a Xen bug that leaves a lock held when domain creation fails. Once that happens, subsequent operations that need the lock hang until reboot.

2. Users who exhaust the available domain IDs after 32,751 domain creations since boot can no longer start or stop qubes. An explicit domain ID request triggers the same failure immediately.

3. The linked fix changes patch 1011 so that failed domain creation releases `domctl_lock`. Xen still returns the expected error, and subsequent locked operations complete.

4. The affected error paths are in the Qubes-specific patch on release4.3. Xen 4.22 already handles allocation failures through a path that releases the lock.

5. I'd check that all three error paths release the lock, including the third path beyond the two cases described. I'd also ask whether ID exhaustion was tested on a full Qubes installation with the patched RPMs.

6. I would have skimmed these sentences:
   - “It asks Xen to create a domain with explicit ID 5, then sends a domctl that takes the lock.”
   - “It creates and destroys domains until the IDs run out, then sends the same domctl.”
   - “Written with AI assistance: AI models found the bug, wrote the fix, ran the tests and wrote this text, with no step done by hand.”

7. There is no “Testing and verification” fold. I'd open “Decisive lines” to see the timeout on the shipped hypervisor and compare it with the successful call after the fix.
