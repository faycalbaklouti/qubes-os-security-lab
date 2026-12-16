# Council RESUBMIT-V3-core-vchan-xen-PR-49-body, round 1 (prose, QubesOS/qubes-core-vchan-xen), author anthropic/claude-opus-5-5

| critic | state | blocking points | verdict | time |
|---|---|---|---|---|
| cut body.md: openai/gpt-6.3-astra | 10 cuts applied, 0 not found | - | - | 35 s |
| reader body.md: openai/gpt-6.3-astra | ok | 0 | lead restated | 30 s |

RESULT: clean (0 open reader points)

Next step for the author: take each cut text as your text, restoring only a required fact a cut removed (the security grounds, a behaviour change, the one case a reviewer would assume was tested), and delete the sentences the reader quoted in answer 6 unless they hold such a fact; the AI disclosure sentence always stays. Done: the text is clean.

## body.md

Cut text: `/srv/lanes/council/RESUBMIT-V3-core-vchan-xen-PR-49-body/round-1/cut-body.md` (10 cuts applied, 0 not found in the text).

### Cuts

- REPLACE "libvchan opens libxenctrl for every connection in the qube, only to check the peer with EVTCHNOP_status, and restricted privcmd blocks that hypercall." WITH "libvchan opens libxenctrl per connection just to check the peer. Restricted privcmd blocks the EVTCHNOP_status hypercall."
- REPLACE "Qubes ships unrestricted privcmd today, so this blocks #9717 but doesn't break current installs." WITH "Current installs are unaffected because Qubes ships unrestricted privcmd."
- REPLACE "dom0 and stubdomains still open libxenctrl at init, so the domctl checks and the @releaseDomain watch from #48 don't change." WITH "dom0 and stubdomains still open libxenctrl at init. The domctl checks and @releaseDomain watch from #48 stay unchanged."
- DELETE "dom0 is detected by "control_d" in /proc/xen/capabilities."
- REPLACE "Other qubes use IOCTL_EVTCHN_STATUS on /dev/xen/evtchn when both the build headers and the running kernel support it." WITH "Other qubes use IOCTL_EVTCHN_STATUS on /dev/xen/evtchn if the build headers and running kernel both support it."
- REPLACE "Built against today's headers, the ioctl code is compiled out." WITH "Builds with today's headers omit the ioctl."
- REPLACE "In that case, with restricted privcmd, libvchan_is_open() can only rely on the ring flags, so a caller can keep waiting after its peer is destroyed." WITH "With restricted privcmd, libvchan_is_open() then relies on ring flags alone. A caller can keep waiting after its peer is destroyed."
- DELETE "Each qube ran either the stock VM kernel or one with the RFC ioctl, with privcmd either unrestricted or restricted."
- REPLACE "With main, a qube with restricted privcmd doesn't boot. With this branch it boots." WITH "With restricted privcmd, qubes boot on this branch but not on main."
- REPLACE "dom0 behaves the same as on main, including the peer-death handling from #48." WITH "dom0 matched main, including #48's peer-death handling."

### Reader

1. This prepares libvchan for restricting privcmd in ordinary qubes without breaking qrexec startup. It moves peer checks to the event channel device where possible, but the required Linux ioctl is still an RFC.

2. In a qube with restricted privcmd, qrexec fails to start and `qvm-start` times out after 150 seconds. Current Qubes installations are unaffected.

3. Ordinary qubes use `IOCTL_EVTCHN_STATUS` when available and otherwise defer opening libxenctrl until the first peer check. dom0 and stubdomains retain their existing checks. With current headers and restricted privcmd, `libvchan_is_open()` relies on ring flags alone.

4. libvchan needs libxenctrl only to check the peer in ordinary qubes. Deferring that dependency lets connections start under restricted privcmd, and the proposed ioctl would allow peer checks without unrestricted access.

5. Why does failure to open libxenctrl fail the peer check, while restricted privcmd can leave a caller waiting indefinitely? I'd want to understand the distinction between those paths and whether we should merge before Linux supports the ioctl. I'd also check peer destruction with both old and new kernels.

6. “I sent it to xen-devel as an RFC on 11 Dec and have had no reply.”

   “Written with AI assistance: AI models found the bug, wrote the patch and this text, and ran the builds and tests on a Qubes OS 4.3.2 test host, with no step checked by hand.”

7. Yes. I'd want to see which combinations of headers, running kernel and privcmd restrictions were tested, particularly whether the peer destruction case was exercised without the proposed ioctl.
