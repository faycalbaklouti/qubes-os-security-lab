# First stress runs of the MSI-X descriptor race: no crash on source builds

On 14 December 2026, stock source builds of Xen 4.19.6 with the Qubes OS patches survived 15,000 map and unmap cycles from a test device model. Three vCPUs of the guest read the MSI-X table during those cycles. The builds also survived 2,500 plus 400 guest-driven teardown cycles. The prototype builds defer freeing MSI descriptors until after an RCU grace period. They passed the same runs and a network regression check.

Later runs in the [main proof](../README.md) crashed the shipped hypervisor from the default `sys-usb` and `sys-net`, with the stock device model. See [advisory 85](../../../advisories/02-outside-threat-model-worth-fixing/85-MEDIUM-xen-msix-descriptor-race-crashes-host.md).

## Results

| Run | Stock debug | Stock release | Prototype debug | Prototype release |
|---|---|---|---|---|
| Test device model maps and unmaps a vector while 3 vCPUs read the table | 15,000 of 15,000 cycles, no crash (`traces/01`) | not run | 15,000 of 15,000 cycles (`traces/02`) | not run |
| Guest turns MSI-X off and on while 3 vCPUs read the table | 2,500 plus 400 cycles, no crash (`traces/05`) | 2,500 plus 400 cycles, 240,057 reads, no crash (`traces/03`) | 2,500 plus 400 cycles (`traces/06`) | 2,500 plus 400 cycles, 240,886 reads (`traces/04`) |
| Linux guest with 3 MSI-X vectors on a passed-through e1000e | not run | not run | 3 of 3 pings (`traces/07`) | 3 of 3 pings (`traces/08`) |

The guest-driven test starts in `traces/01` but prints no result, so the stock debug figures come from `traces/05`. The crash marker sections at the end of the stock logs are empty.

## Setup

- Xen 4.19.6 with the 80 Qubes OS patches, built from source in debug and release, stock and with prototype changes for all eleven bugs of this audit.
- Nested under QEMU Q35 with KVM and emulated Intel VT-d. KSM was on in the outer host, which changes timing.
- A small dom0 with the `xl` toolstack. The guests are Xen Test Framework HVM tests with 4 vCPUs and an emulated e1000e with 5 MSI-X vectors. A Xen Test Framework PV domain played the device model. The lab gave it device-model rights over the guest with `xc_domain_set_target`.

| Source build | Start of the `xen.gz` sha256 |
|---|---|
| Stock debug | `6bc2bba551efb759` |
| Stock release | `bb132c07281e3084` |
| Prototype debug | `363ab09110edc3ad` |
| Prototype release | `9a193be6fd3c96b9` |

## Reproduce

`poc/msix-race-main.c` is the guest that turns MSI-X off and on while its other vCPUs read the table. `poc/h3-hammer-main.c` is the guest that only reads the table during the map and unmap cycles of the test device model.

## Notes on the logs

Only lab paths changed, to `/root/lab/`.

Models used: finding, these runs and the test guests by Gemini 4 Neon, Gemini 4 Carbon, Kimi K3.1, Claude Opus 5.5 and Claude Fable 5.2, review of these logs by Claude Opus 5.5 and Claude Fable 5.2, text by Claude Opus 5.5, review of this text by GPT 6.3 Astra.

Written with AI assistance.
