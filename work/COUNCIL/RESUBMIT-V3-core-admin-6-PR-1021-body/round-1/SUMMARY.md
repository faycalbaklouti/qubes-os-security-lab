# Council RESUBMIT-V3-core-admin-6-PR-1021-body, round 1 (prose, QubesOS/qubes-core-admin), author claude-opus-5-5

| critic | state | blocking points | verdict | time |
|---|---|---|---|---|
| cut body.md: openai/gpt-6.3-astra | 8 cuts applied, 0 not found | - | - | 31 s |
| reader body.md: openai/gpt-6.3-astra | ok | 0 | lead restated | 28 s |
| cut title.txt: openai/gpt-6.3-astra | 0 cuts applied, 0 not found | - | - | 21 s |
| reader title.txt: openai/gpt-6.3-astra | ok | 0 | lead restated | 32 s |

RESULT: clean (0 open reader points)

Next step for the author: take each cut text as your text, restoring only a required fact a cut removed (the security grounds, a behaviour change, the one case a reviewer would assume was tested), and delete the sentences the reader quoted in answer 6 unless they hold such a fact; the AI disclosure sentence always stays. Done: the text is clean.

## body.md

Cut text: `/srv/lanes/council/RESUBMIT-V3-core-admin-6-PR-1021-body/round-1/cut-body.md` (8 cuts applied, 0 not found in the text).

### Cuts

- REPLACE "A qube can write to a block device that its backend qube offers read-only, if the device comes from a required assignment that doesn't ask for read-only. This happens when the qube starts, for an assignment made with `qvm-block assign --required` without `read-only=yes`." WITH "At startup, a qube can write to a block device its backend qube offers read-only if assigned with `qvm-block assign --required` without `read-only=yes`."
- REPLACE "With a loop device made read-only with `blockdev --setro`, the write lands in the backing file." WITH "The write reaches the read-only loop device's backing file."
- DELETE "Dynamic attach doesn't have this problem: it makes such a device read-only and refuses `read-only=no`."
- REPLACE "A required device never goes through that function. Instead, `xen.xml` renders it into the libvirt config at qube start, using only the options of its assignment." WITH "Required devices bypass that function: at startup, `xen.xml` renders the libvirt config using only the assignment options."
- REPLACE "With this change, `xen.xml` adds `read-only=yes` to a copy of the options of a required block device in mode r. The stored assignment stays the same." WITH "For required block devices in mode r, `xen.xml` now adds `read-only=yes` to a copy of the assignment options."
- REPLACE "I put the check there and not in `devices/block.xml`, because qubesd also renders `block.xml` on detach." WITH "The check belongs here because qubesd also renders `devices/block.xml` on detach."
- DELETE "One limit is visible to users."
- REPLACE "Dynamic attach refuses that combination with an error, but I think refusing to start the qube would change more than the bug does." WITH "Dynamic attach rejects that combination, but refusing to start the qube would be a broader change."

### Reader

1. A qube can write to a block device its backend offers read-only when the device is required at startup. The fix makes the startup path honor the backend’s read-only mode, even if the assignment requests write access.

2. Users who assign a read-only block device with `qvm-block assign --required` without `read-only=yes` can have the receiving qube modify the backing file.

3. For required block devices in mode `r`, `xen.xml` sets `read-only=yes` on a copy of the assignment options before rendering the libvirt configuration.

4. Startup bypasses the check used by dynamic attach. Putting the check in `xen.xml` avoids changing detach behavior. Overriding `read-only=no` lets the qube start rather than introducing a new startup failure.

5. I’d check that writable devices still honor the assignment, that the saved assignment stays unchanged, and that both omitted and explicit `read-only=no` options are covered. I’d also ask whether the fix will be backported to `release4.3`.

6. “Written with AI assistance: AI models found the bug, wrote the fix, the test and this text, and ran the tests on Qubes OS 4.3.2 and in a container, with no check by hand.”

7. Yes. I’d want to see that the same write modified the backing file before the fix and failed afterward, and that a writable device still worked.

## title.txt

Cut text: `/srv/lanes/council/RESUBMIT-V3-core-admin-6-PR-1021-body/round-1/cut-title.txt` (0 cuts applied, 0 not found in the text).

### Cuts

- none

### Reader

1. This is about required block devices whose backend marks them read-only. The change makes Qubes respect that setting when attaching them.

2. The title implies that Qubes ignores the backend’s read-only setting for required block devices. The consequence and who experiences it are not stated.

3. It honors the backend’s read-only mode for required block devices.

4. Not stated.

5. Does the current behavior cause attachment to fail or allow writes? What happens when the assignment explicitly requests read-write access? Do writable devices still attach normally?

6. None.

7. Yes. I’d want to see the original failure, confirmation that the attached device is read-only in the target qube, and a regression check with a writable device.
