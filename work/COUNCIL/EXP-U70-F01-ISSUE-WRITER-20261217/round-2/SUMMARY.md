# Council EXP-U70-F01-ISSUE-WRITER-20261217, round 2 (issue, QubesOS/qubes-issues), author anthropic/claude-opus-5-5

| critic | state | blocking points | verdict | time |
|---|---|---|---|---|
| cut issue-title.txt: openai/gpt-6.3-astra | 0 cuts applied, 0 not found | - | - | 20 s |
| reader issue-title.txt: openai/gpt-6.3-astra | ok | 0 | lead restated | 30 s |
| cut issue-body.md: openai/gpt-6.3-astra | 12 cuts applied, 0 not found | - | - | 40 s |
| reader issue-body.md: openai/gpt-6.3-astra | ok | 0 | lead restated | 35 s |

RESULT: clean (0 open reader points)

Next step for the author: take each cut text as your text, restoring only a required fact a cut removed (the security grounds, a behaviour change, the one case a reviewer would assume was tested), and delete the sentences the reader quoted in answer 6 unless they hold such a fact; the AI disclosure sentence always stays. Done: the text is clean.

## issue-title.txt

Cut text: `/srv/lanes/council/EXP-U70-F01-ISSUE-WRITER-20261217/round-2/cut-issue-title.txt` (0 cuts applied, 0 not found in the text).

### Cuts

- none

### Reader

1. The issue concerns memory mapping in PV dom0 on the qubes-dev kernel. A qube's ioreq page can be mapped over dom0's own RAM.

2. PV dom0 can overwrite an existing RAM mapping. The consequences for users and whether an untrusted qube can trigger this are not stated.

3. Not stated.

4. Not stated.

5. I'd ask which configurations are affected, who controls the mapping, and what evidence establishes the security impact.

6. None. I read the entire title.

7. Yes. I'd want to see the evidence for the security classification. No “Testing and verification” section is visible in the supplied text.

## issue-body.md

Cut text: `/srv/lanes/council/EXP-U70-F01-ISSUE-WRITER-20261217/round-2/cut-issue-body.md` (12 cuts applied, 0 not found in the text).

### Cuts

- REPLACE "The code comes from commit" WITH "Introduced by commit"
- REPLACE "Two independent test runs set this up and showed it, but neither showed the qube taking control of dom0 or reading dom0 data." WITH "Two independent runs confirmed this, but neither showed the qube controlling dom0 or reading dom0 data."
- REPLACE "In another boot, the aliased dom0 page held the address of the last MMIO request of the qube." WITH "In another boot, the aliased dom0 page held the qube's last MMIO request address."
- REPLACE "Only the second run checked the tree: it was out of order in one extra unmodified boot, and it had a stale end offset in all three compared boots, the one with the prototype included." WITH "Only the second run checked the tree. It found an ordering error in one extra unmodified boot and a stale end offset in all three compared boots, including the prototype."
- REPLACE "Found by reading only:" WITH "Code inspection only:"
- REPLACE "Two runs tested this independently, each with its own kernel build and test programs on a fresh system." WITH "Each independent run used its own kernel build, test programs and fresh system."
- REPLACE "Each run tested three cases, each on a fresh boot: unmodified, with the prototype, and unmodified again." WITH "Each run used fresh boots: unmodified, with the prototype, then unmodified again."
- REPLACE "Both runs got the same pages and the same results in all three cases." WITH "Both runs matched on pages and results in all three cases."
- REPLACE "They differ in the notifications of the qube: in the second run, the two unmodified cases received none of its three `QUEUE_NOTIFY` kicks, and the cause wasn't found." WITH "Notifications differed: in the second run, neither unmodified case received any of the qube's three `QUEUE_NOTIFY` kicks. The cause is unknown."
- DELETE "A test program did what qubes-vhost-frontend does."
- REPLACE "The real frontend and qubes-virtgpu-host didn't run, and nothing ran on bare metal." WITH "Neither the real frontend nor qubes-virtgpu-host ran. Both runs used KVM."
- DELETE "After the ioreq server and the qube are destroyed:"

### Reader

1. A change to the unreleased Qubes development kernel can cause a guest’s MMIO requests to appear in dom0 RAM. The report describes a prototype that fixes the incorrect mapping but leaves a separate bookkeeping problem unresolved.

2. Affected systems need a PV dom0 running the development kernel and serving a VirtIO device for a qube. Under certain memory allocations, a dom0 process can receive an uncleared page, and the guest can remain stuck during destruction. No released Qubes kernel is affected. Neither test demonstrated control of dom0 or disclosure of dom0 data to the guest.

3. The prototype gives the request page a dedicated mapping and removes it when the server is freed. It also moves a VMA read inside the lock. It leaves the interval tree inconsistency unresolved.

4. A dedicated mapping avoids replacing an existing dom0 RAM mapping. The report doesn't explain why the prototype retains the problematic use of `vm_pgoff`.

5. Is the prototype intended for submission, or will the proposed fix also address the interval tree inconsistency? I'd want to see that normal VirtIO operation and teardown still work, and that the remaining bookkeeping problem is resolved or tracked separately.

6. I would have skimmed these sentences:

   > Only the second run checked the tree.

   > It found an ordering error in one extra unmodified boot and a stale end offset in all three compared boots, including the prototype.

   > The [version sent upstream in July](https://lore.kernel.org/all/20260708082934.16038-1-val@invisiblethingslab.com/) maps the page the same way.

   > Written with AI assistance: Claude Opus 5.5 found the bug and wrote the prototype and this text, Gemini 4 Neon and Carbon retested the bug and the prototype, GPT 6.3 Astra reviewed the text, and no step was checked by hand.

7. Yes. The outcome depends on a particular memory allocation, so I'd want to understand how the two independent runs established the result and what normal operation they checked with the prototype.
