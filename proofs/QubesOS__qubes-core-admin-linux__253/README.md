# End-to-End Proof: QubesOS/qubes-core-admin-linux#253

PR head tested: `6b501059a2687d66108091469b658ff1cdeec568` (base: `f2120f69f8fa906698d994c68880c48a2ee87ddd`)

## Environment

- Host: live Qubes OS 4.3.2 dom0 (`xen_version: 4.19.6`, `6.18.64-1.qubes.fc41.x86_64`, KSM enabled on L0 KVM host; functional `xen_gntalloc` limit test)
- Built RPMs installed: `qubes-core-dom0-linux-4.4.1-1.stock.a2ff2c3b2864.fc41.x86_64.rpm` vs `qubes-core-dom0-linux-4.4.1-1.pr253.6b501059a268.fc41.x86_64.rpm` (restored after test)

## Results

| Scenario on live Qubes OS 4.3.2 dom0 | Stock RPM (`f2120f6`) | PR #253 RPM (`6b50105`) |
|---|---|---|
| `/sys/module/xen_gntalloc/parameters/limit` after RPM install | `1024` | `65536` (raised immediately by `%post`) |
| `IOCTL_GNTALLOC_ALLOC_GREF` for 2,048 grant pages in dom0 | Failed (`ENOSPC`: `No space left on device`) | Succeeded (`READY base_gref=2100 count=2048`) |
| `udevadm trigger --settle --action=add /sys/module/xen_gntalloc` from `1024` | Remained `1024` | Raised to `65536` by `50-qubes-xen-gntalloc.rules` |
| Regression: custom `/etc/modprobe.d` `limit=131072` override | N/A | Preserved (`131072` after udev trigger, `%post`, and `modprobe -c`) |

## Scope Not Covered

A full dom0 initramfs rebuild + reboot with `xen_gntalloc` unloaded/reloaded from initramfs was not required because `xen_gntalloc` is already loaded in running Qubes 4.3.2 dom0 and both the `50-qubes-xen-gntalloc.rules` udev `add` path and `modprobe -c` merge order were verified live.

<!-- models: QubesOS/qubes-core-admin-linux#253 -->
## Models used for each step of QubesOS/qubes-core-admin-linux#253

From the lanes' transcripts and records, refusal fallbacks included.

| Step | Model |
|---|---|
| finding | unknown (attribution record) |
| verification | Claude Opus 5.5 (12 Dec, lane L8-e2e-build-boot; attribution record) |
| code | Gemini 4 Carbon wrote 66 of the 103 distinct added lines of 6b501059 (attribution record); not kept, nothing is pushed |
| review | Claude Fable 5.2 and Gemini 4 Carbon (11 Dec; attribution record), GPT 6.3 Astra and Gemini 4 Neon (council RCALW2-253, 15 Dec: both chose withdrawal), GPT 6.3 Astra (this lane: plan round 1, chose withdrawal; reply round 2, cut and reader test, clean; council RESUBMIT-V3-core-admin-linux-2-PR-253) |
| text | closing comment by Claude Fable 5.1 (prose_writer.py --kind reply in a clean context; /srv/prose-writer/RESUBMIT-V3-core-admin-linux-2-PR-253/MODEL.txt), cuts by GPT 6.3 Astra, disclosure by Claude Opus 5.5 |
| kind judgement | [bug:mid] stays on the title; availability only, no security claim (Claude Opus 5.5, this lane; GPT 6.3 Astra agreed in plan round 1) |
| decision | Claude Opus 5.5 (lane RESUBMIT-CODE-core-admin-linux-w2 on 15 Dec, confirmed in this lane on 16 Dec) |
<!-- /models: QubesOS/qubes-core-admin-linux#253 -->
