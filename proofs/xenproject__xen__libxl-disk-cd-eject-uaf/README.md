# Dangling libxl timers and watches after a stub-domain CD-ROM media change

A failed CD-ROM media change can leave dom0's libxl with references to freed operation state. The security concern is that the failure is on a path that handles a connection from a compromised Linux device-model stub domain.

## Affected sources

| Version or source | Finding | Reference |
| --- | --- | --- |
| Upstream Xen 4.20.0 and later code containing the same path | The first upstream release with the affected path was 4.20.0. This is not a test of every later release. | `a18b50614d97` |
| Qubes OS 4.4 development source | The failure path can free the operation state while the libxl timer list and watch slots still refer to it. | `libxl_disk.c:958`, `1054-1056`, `1197-1202`, `1222-1226`, `1611-1624` |
| Qubes OS 4.3 source | Not affected by this path. Libxl rejects CD-ROM media changes for stub domains before reaching it. | `libxl_disk.c:896-899` |

## Evidence and limits

The source review traced the affected references to the operation state that libxl frees on failure. The references are in `CTX->etimes` and `CTX->watch_slots[]`. Cleanup should unregister both before freeing that state.

The verification notes report an AddressSanitizer heap use-after-free and a segmentation fault. This summary does not include raw output. The evidence does not show a reproduction on a shipped Qubes system, code execution, or an isolation escape. The Qubes OS 4.3 result is a source comparison, not a runtime test.

Written with AI assistance: GPT-6.2 Sol drafted it, GPT-6.3 Astra fact-checked it, Claude Opus 5.5 verified the source, Gemini 4 Neon handled discovery, lab testing and triage, and no human checked it by hand.
