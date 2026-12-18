# No Qubes OS repository ships the VirtIO-GPU device server, and where the audited code stood

On 14 and 18 December 2026, none of the Qubes OS repositories checked packaged the VirtIO-GPU device server or its supporting code. No checked dom0 had one installed either. So no guest could be run against the device server on Qubes OS, and the live runs of the audit used the code of the server directly ([finding 1](../QubesOS__qubes-virtgpu-host__xen-grant-lifetime/README.md)).

## Package checks

The search matched `virtgpu`, `vhost`, `virglrenderer`, `rutabaga`, `cross-domain` or `wl-cross` anywhere in package names.

| When | What was checked | Result |
|---|---|---|
| 14 Dec, about 11:50 UTC ([log](logs/preview-packages-check.log)) | the package lists of the development repositories: `rdevel` for dom0 (fc41) and for templates (fc41 to fc45) in `current`, `current-testing` and `security-testing`, and the Debian `rdevel` suites for templates | no match. There is no R4.4 tree. A control search finds `qubes-core-agent` packages, so the parser reads the lists. |
| 14 Dec | dom0 of an R4.4 development lab (`qubes-core-dom0-4.4.1-1.96`, Xen 4.22.0), read only | nothing installed, nothing in its cached package lists |
| 14 Dec | dom0 of the R4.3 system nested in KVM that finding 1 used ([log][single-qube]) | the search listed only the three packages of the GUI daemon |
| 14 Dec | dom0 of the bare-metal R4.3 system of finding 1 ([log][bare-metal]) | `dom0 virtgpu/vhost/virgl packages: none` |
| 18 Dec, 07:24 UTC ([log](logs/repo-check.log)) | the R4.3 repositories `current`, `current-testing` and `security-testing` for dom0 and templates, and the Debian R4.3 suites for templates | no match. Every R4.4 path answered 404. |

The check of 18 December didn't cover the `rdevel` repositories.

## Heads

| Repository and branch | Audited | 18 Dec, 07:24 UTC |
|---|---|---|
| QubesOS/qubes-virtgpu-host `main` | `b81683f9b12d` | unchanged |
| QubesOS/qubes-vhost-frontend `xenbus` | `890f0694ddef` | `2df70bc8c71b`, 4 commits later |
| QubesOS/vhost `xen-frontend` | `479090d4e285` | unchanged |
| QubesOS/rust-vmm-xen `virtio-pvh` | `96695ad21678` | unchanged |
| QubesOS/rust-vmm `os-handle` | `f811a5d05cef` | unchanged |
| magma-gpu/rutabaga_gfx `main` | `5b1daf876a5d` | `481477db08f0` |
| virglrenderer `main` | `9dd172116e79` | `b8fcefb946ad` |

The audit recorded the heads at 06:38, 09:49 and 13:44 UTC on 14 December. None moved during the audit ([first](logs/heads-first.txt), [second](logs/heads-second.txt), [last](logs/heads-end-of-audit.txt)).

[heads-at-publication.log](logs/heads-at-publication.log) also checks the statements that depend on the newer heads:

- The four new commits of the frontend still don't offer the backend-request channel that the device server needs, and the source has no shared-memory handler. This was a source search for feature names, not a live test.
- On virglrenderer main, the check that the blob-size fix adds, `ALIGN_POT(obj->base.size, getpagesize()) != blob_size`, is in the msm and asahi renderers only, not in amdgpu ([advisory 11](../../advisories/04-community-projects/11-MEDIUM-virglrenderer-amdgpu-gem-blob-size.md)).
- 1.3.0 is still the newest tag. No tag contains the fixes 9368c896 and 375e6cb9 ([finding 6](../virgl__virglrenderer__1.3.0-missing-drm-fixes/README.md)).

## Files

- `logs/preview-packages-check.log`: the check of 14 December.
- `logs/repo-check.log` and `repo-check.sh`: the check of 18 December.
- `logs/heads-first.txt`, `logs/heads-second.txt`, `logs/heads-end-of-audit.txt`: the heads during the audit.
- `logs/heads-at-publication.log` and `heads-check.sh`: the heads on 18 December, with the checks above.

The logs are unchanged apart from these replacements: host names became "lab host" and "nested dom0", and the name of a lab of another audit became "R4.4 development lab of another audit". [preview-packages-check.log](logs/preview-packages-check.log) calls the single-qube log of finding 1 `live-xen-gntdev-nested.log`. In this tracker it is `live-single-qube-first-attempt.log`. The [audit notes](../../docs/audits/exp-u35-2026-12-14.md) cover the findings.

[single-qube]: ../QubesOS__qubes-virtgpu-host__xen-grant-lifetime/logs/live-single-qube-first-attempt.log
[bare-metal]: ../QubesOS__qubes-virtgpu-host__xen-grant-lifetime/logs/live-two-domain-bare-metal.log

Models used: package and head checks of 14 December by Claude Fable 5.2, Claude Opus 5.5 and Gemini 4 Carbon, verification check on bare metal by Gemini 4 Carbon, repository and head checks of 18 December and the text by Claude Opus 5.5, text review by GPT 6.3 Astra.

Written with AI assistance.
