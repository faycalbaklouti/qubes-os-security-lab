# VERIFY-VIRTGPU-20261221: summary

One of the three Gemini 4 Neon leads on QubesOS/qubes-virtgpu-host `5b5ebc7c0740` holds, and the other two are code notes. The Xen ring use-after-unmap reproduces in a harness on the exact reviewed head with the pinned dependencies. It is the residual of our tracker-only finding EXP-U35-F01, not a new finding. Nothing was posted, queued or pushed, and no public step is warranted: the server isn't shipped, and the two other leads affect only availability.

```
VERDICT qubes-virtgpu-host-delayed-free-epoll-token.md: code-note
VERDICT qubes-virtgpu-host-ptrguard-uaf-attached-context.md: confirmed-source
VERDICT qubes-virtgpu-host-shareable-blob-get-os-handle-bounds.md: code-note
```

Reasons, code references, threat-model placement, duplicate checks and test plans are in `VERIFY.md`. Harness sources, scripts and logs are in `harness/`.

skills loaded: qubes-code-quality (SKILL.md and references/repos/qubes-virtgpu-host.md), qubes-description-quality, clear-human-communication 2026-12-21T11:01Z; the D0 section of qubes-description-quality was read again at 11:28Z before the records were written. No context compaction happened in this session.

## What was done

| Step | Result |
|---|---|
| Source review of the three leads | every hop read at `5b5ebc7` and at the pinned revisions (rust-vmm `119e328d1daf`, rutabaga fork `ec9b7409aa7b`, vhost-user-backend 0.24.0, vhost 0.18.0, virtio-queue 0.18.0), plus qubes-vhost-frontend `2df70bc8c71b` and linux-next qubes-dev `3d13cb0c61f3` |
| Harness for lead 2 | the tracker's gntdev-shim harness, adapted to the current `Renderer` API and built as an example of the crate with `cargo build --locked`. Plain arm passes; unref, detach-backing and a second attach-backing while attached crash in the freed page, or write the reply into an unrelated mapping that reuses the address; the Linux order (context detach first) stays clean |
| Harness for lead 3 | one shareable-blob create with 256 entries (4 KiB) makes the server attempt a 2 GiB allocation and abort under a 1.5 GiB cap; 1 and 16 entries give 17 MiB and 197 MiB peak RSS |
| Checks for lead 1 | the running server keeps the inherited soft fd limit of 1024 in both capset modes; its fds 0 to 10 are long-lived startup descriptors; a Qubes OS 4.3.2 dom0 (perf3bm) defaults to soft 1024 and hard 524288 |
| Duplicate search | GitHub: QubesOS/qubes-virtgpu-host (only #1, closed), valpackett/rutabaga_gfx (no issues or PRs), rust-vmm/vhost (nothing on the token width). Ours: `docs/submissions.md`, the GitHub snapshot, JUDGE-QUEUE items/claimed/done/held, tracker and R/ |

Hosts: aws2 (boot_id `e8ad5338-df7d-4ce8-b79d-67546ebeb636`, KSM on, 0 pages shared) ran all builds and harness runs in throwaway `localhost/sgl-bins-build:f44` containers. perf3bm (boot_id `7824a2b8-eb42-41a8-83e8-a7c58072aefd`) answered one read-only `systemctl show`. The lab host aws only served files: the read-only clones, the tracker, and this folder.

## Not done, and why

- The magma-gpu/rutabaga_gfx and QubesOS/qubes-issues searches weren't run, because the shared anonymous GitHub quota was used up. Lead 2 sits in how qubes-virtgpu-host owns the mappings, so an upstream rutabaga issue wouldn't change its verdict.
- No live Xen run on `5b5ebc7`. The harness replaces gntdev, and `VERIFY.md` describes the two-domain run that would add the live tier for lead 2.
- The cross-thread case of lead 2 (the cross-domain worker writing a channel-ring reply while the vring thread unmaps) is source only.
- Renderer start-up with the `drm` capset wasn't exercised, because the container has no GPU. The fd-limit check ran before the first queue event, which is when the renderer starts.

## For the orchestrator

- Lead 2: update the tracker proof `proofs/QubesOS__qubes-virtgpu-host__xen-grant-lifetime` with the three residual arms and two corrections. The plain arm now passes on `5b5ebc7`. The page's reason "the published frontend can't drive the server" no longer holds since `c1a7709aeaa1`. Keep it tracker-only until the Xen preview ships, then judge the kind again.
- Leads 1 and 3: tracker notes at most, because non-security submissions are stopped.
- No item was queued, and there is no proof-for-publish folder. Nothing in this lane needs publishing now. The harness logs can feed the tracker update above.

## Style check

`style-check --kind issue` ran on `VERIFY.md` as information only, since the file is an internal lane record and isn't posted. Its 13 FAILs all come from posting rules: no disclosure trailer, no title tag, and the internal IDs (EXP-U35-F01 to F04), host names (aws2, perf3bm) and process words ("judge", "orchestrator") that an internal record needs. The two remaining WARNs are both W11 identifier density. The first is in the pointer to the tracker's two-domain programs, and the second is in the rerun instructions. Both lines need the exact file names and API names so someone can rerun the tests. An earlier draft had 27 WARNs, and the rewrite fixed the other 25.

## Model record

From this session's transcript (`PI_SESSION_FILE`): all 50 assistant messages up to the writing of this file came from `anthropic/claude-opus-5-5`. No refusal-fallback model answered any part.

| Step | Model |
|---|---|
| Source review and verdicts for the three leads | Claude Opus 5.5 |
| Harness adaptation (`harness/xen_ring_lifetime.rs`, the container scripts) | Claude Opus 5.5; `harness/gntshim.c` is unchanged from the tracker proof |
| Builds and harness runs | Claude Opus 5.5 |
| Duplicate search | Claude Opus 5.5 |
| Records (`VERIFY.md`, `SUMMARY.md`, `STATUS`) | Claude Opus 5.5 |

The leads under review were written by Gemini 4 Neon (`ai-gateway/gemini/gemini-4-neon`, xhigh) in UPSTREAM-DELTA-20261221T1030Z, per that lane's model record, so this check comes from another model family. The harness is test code that only exercises the finding, not fix code, and this lane wrote no fix.
