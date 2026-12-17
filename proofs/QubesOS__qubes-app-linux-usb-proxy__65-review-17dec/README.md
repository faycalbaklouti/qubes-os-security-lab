# qubes-app-linux-usb-proxy#65: the attachment cache, updated only after attach or detach succeeds

This is the proof for the revision of [QubesOS/qubes-app-linux-usb-proxy#65](https://github.com/QubesOS/qubes-app-linux-usb-proxy/pull/65) that answers ben-grande's review of 17 Dec 2026. The cache entry should be dropped on any exception, because a paused qube raises `QubesVMNotRunningError`. The cache should change only after attach or detach succeeds, without duplicate events.

## The branch

| Commit | Tree | Change |
|---|---|---|
| `q-dev: update the cache after attach or detach succeeds` | `86a6ae6f` | The attach and detach handlers set the cache entry after the qrexec call succeeds. For cached ports, the QubesDB watch defers attachment changes until the call ends, then compares the attachments again. Only one attach or detach can run per port at a time. |
| `q-dev: list attachments from the cache again` | `f23d6ed8` | fbe494a by Ben Grande, reverted on main in 9d4e53d, with the backend fixed in the listed Port. |
| `q-dev: add tests for attachments listed from the cache` | `642897d8` | Tests 031 to 037 in `TC_30_USBProxy_core3`. |

The commits are in [branch-patches/](branch-patches/). Their hashes change when the commits are signed, but the trees don't.

## End to end on bare-metal Qubes OS 4.3.2

The host ran Xen 4.19.6 and `qubes-core-dom0-4.3.53`, all on one boot. Two temporary app qubes from the Fedora 44 template ran the 4.3.6 VM package. The backend qube has a USB mass-storage stick made with dummy_hcd and configfs ([e2e/gadget.sh](e2e/gadget.sh)). The other qube is the frontend.

dom0 ran the signed stock 4.3.6 package ([e2e/stock-sig.txt](e2e/stock-sig.txt)). It also ran three builds of the repository's spec, made in a Fedora 41 container ([build/](build/)). The builds cover the previous PR head 227e4ad, this branch with tree `642897d8`, and this branch without the QubesDB hold. [e2e/run-v4.sh](e2e/run-v4.sh) runs nine cases per package, and [e2e/all-v4.sh](e2e/all-v4.sh) swaps the packages under the lab lock. [e2e/events.py](e2e/events.py) records the attach and detach events that the frontend gets.

| Case | stock 4.3.6 | PR head 227e4ad | this branch | this branch without the hold |
|---|---|---|---|---|
| A attach, detach | works | works | works | works |
| B detach after a qubesd restart | works | works | works | works |
| C failed attach | not listed | not listed | not listed | not listed |
| D failed detach, then detach | still listed, then detached | still listed, then detached | still listed, then detached | still listed, then detached |
| E attach to a paused frontend, unpause, attach | not listed, then attached | listed as attached; the next attach is refused as already attached, and detach fails | not listed, then attached | not listed, then attached |
| F detach from a paused backend, unpause, detach | still listed, then detached | no longer listed; detach is refused as not attached, and the stick stays in the frontend | still listed, then detached | still listed, then detached |
| G 5 attach and detach cycles: attach / detach events the frontend gets | 5 / 5 | 5 / 5 | 5 / 5 | 10 / 5 |
| H detach that disconnects the stick and then fails | not listed, no detach event | not listed, 1 detach event | not listed, 1 detach event | not listed, 1 detach event |
| I two detaches at once | the second fails in the backend | the first is refused as not attached | the second is refused as already being attached or detached | the second is refused as already being attached or detached |

Logs: [e2e/v4-stock.txt](e2e/v4-stock.txt), [e2e/v4-pr65head.txt](e2e/v4-pr65head.txt), [e2e/v4-head.txt](e2e/v4-head.txt) and [e2e/v4-nohold.txt](e2e/v4-nohold.txt). The event logs of cases G, H and I are next to them. Each run ended with the stock package back, `rpm -V` clean and both qubes removed ([e2e/restore.txt](e2e/restore.txt), [e2e/swap-log.txt](e2e/swap-log.txt)).

In case G, the backend writes the attachment to QubesDB before the frontend's attach call ends. Without the hold, the frontend got 10 attach events for 5 attaches.

The tests used one backend, one device and no Devices widget. The paused cases used `qvm-pause`. A failed attach was forced by moving `qubes.USBAttach` away in the frontend. To force a failed detach, `qubes.USBDetach` exited 1 either immediately or after the real detach. Only unit tests covered unplugging during a call. If the QubesDB watch first sees an uncached port during an attach, it can report the attachment. The caller then reports it again.

## Unit tests

[unit/SUMMARY.txt](unit/SUMMARY.txt) has `TC_30_USBProxy_core3` on a build host (Python 3.12.3), with the current qubes-core-admin and qubes-core-qrexec on the module path and no qube involved.

| Tree | Result |
|---|---|
| main 9d4e53d; each commit of the branch alone | 15; 15, 15 and 22 tests OK |
| PR head 227e4ad with this branch's tests | both paused subtests, 034 and 035 fail |
| branch without the QubesDB hold | 034 and 036 fail |
| branch without the comparison after the call | 035 and 036 fail |
| branch without the one-call-per-port check | 037 fails |

CI's mypy command finds no issues on this branch ([unit/mypy.log](unit/mypy.log)).

Written with AI assistance: Claude Opus 5.5 adapted Ben Grande's `fbe494a`, wrote the remaining changes and this page, and ran the tests. Nothing was checked by hand.

<!-- models: QubesOS/qubes-app-linux-usb-proxy#65 -->
## Models used for each step of QubesOS/qubes-app-linux-usb-proxy#65

From the lanes' transcripts and records, refusal fallbacks included.

| Step | Model |
|---|---|
| finding | ben-grande's review comment (a person) |
| verification | Claude Opus 5.5 (this lane, 17 Dec: TC_30 arms on a build host, live runs on bare-metal Qubes OS 4.3.2 with stock 4.3.6, PR head 227e4ad, this branch and this branch without the hold); earlier runs: Claude Opus 5.5 (lane RESUBMIT-V3-app-linux-usb-proxy; B2B and L4-e2e-net sessions per attribution-v1.json) |
| code | Claude Opus 5.5 (this lane; the code the reply reports, see RESUBMIT-V3-app-linux-usb-proxy-2-PR-65) |
| review | GPT 6.3 Astra (reply round 1, cut and reader, clean), GPT 6.3 Astra (code: plan, patch and shape rounds of RESUBMIT-V3-app-linux-usb-proxy-2-PR-65), GPT 6.3 Astra (openai/gpt-6.3-astra): plan round 1 and prose round 2 of the proof page this reply links (/srv/qubes-lab/runs/completion-20261212/COUNCIL/RESUBMIT-V3-app-linux-usb-proxy-2-PR-65-proof) |
| text | Claude Opus 5.5 (prose_writer.py, MODEL.txt claude-opus-5-5), cut by GPT 6.3 Astra; final text was the cut text byte for byte until the N3 change; N3 change after reply round 1 ("so only the caller sends the event" -> "so it sends no second event", plus one sentence naming the gap the proof page states): Claude Opus 5.5 (anthropic/claude-opus-5-5, this lane, 17 Dec ~18:2xZ); N3-REVIEW change (reviewed by GPT 6.3 Astra, RESUBMIT-V3-app-linux-usb-proxy-2-N3-REVIEW/VERDICT.md, changes needed): gap sentence reworded without timing or certainty, "as before" and "still" cut, ", so it sends no second event" cut: Claude Opus 5.5 (anthropic/claude-opus-5-5, this lane, 17 Dec ~18:40Z); N3-REVIEW-2 change (reviewed by GPT 6.3 Astra, RESUBMIT-V3-app-linux-usb-proxy-2-N3-REVIEW-2/VERDICT.md, changes needed): opening limited to the handlers' own writes: Claude Opus 5.5 (anthropic/claude-opus-5-5, this lane, 17 Dec ~19:20Z); waiting for the re-review |
| kind judgement | none (reply to a maintainer, no title tag) |
<!-- /models: QubesOS/qubes-app-linux-usb-proxy#65 -->
