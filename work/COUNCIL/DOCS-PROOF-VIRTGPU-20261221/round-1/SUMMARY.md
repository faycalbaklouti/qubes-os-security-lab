# Council DOCS-PROOF-VIRTGPU-20261221, round 1 (prose, faycalbaklouti/qubes-os-security-lab), author anthropic/claude-opus-5-5

| critic | state | blocking points | verdict | time |
|---|---|---|---|---|
| cut docs.patch: openai/gpt-6.3-astra | 14 cuts applied, 0 not found | - | - | 41 s |
| reader docs.patch: openai/gpt-6.3-astra | ok | 0 | lead restated | 41 s |

RESULT: clean (0 open reader points)

Next step for the author: take each cut text as your text, restoring only a required fact a cut removed (the security grounds, a behaviour change, the one case a reviewer would assume was tested), and delete the sentences the reader quoted in answer 6 unless they hold such a fact; the AI disclosure sentence always stays. Done: the text is clean.

## docs.patch

Cut text: `/srv/lanes/council/DOCS-PROOF-VIRTGPU-20261221/round-1/cut-docs.patch` (14 cuts applied, 0 not found in the text).

### Cuts

- REPLACE "ring replies can go through a guest mapping that is already gone" WITH "ring replies can use a stale guest mapping"
- REPLACE "The reply then crashes the server, or it lands in whatever the server mapped at that address in the meantime." WITH "The reply then crashes the server or lands in whatever replaced the mapping."
- DELETE "The three commands are still open."
- REPLACE "When the guest attaches a blob to a cross-domain context, the context keeps its own copy of the pointers and writes its replies through them later." WITH "When the guest attaches a blob, the cross-domain context copies the pointers and later writes replies through them."
- DELETE "The frontend is no longer part of the reason."
- DELETE "No run here used the frontend."
- REPLACE "These runs used the server's real `Renderer` at `5b5ebc7c0740`, built with the pinned revisions of its dependencies." WITH "The harness used the server's real `Renderer` at `5b5ebc7c0740` with its pinned dependencies."
- REPLACE "the same, and the unrelated page stays 0" WITH "same; unrelated page stays 0"
- DELETE "The last row is the order the Linux driver uses."
- DELETE "That fixes the case of the 14 December runs, not the three commands."
- DELETE "No run used it."
- REPLACE "The review of main on 21 December found two more defects in the server. Both only affect availability, so they stay code notes with no security impact shown." WITH "Both defects found on main on 21 December affect only availability. No security impact was shown."
- REPLACE "The three logs of 21 December are copied without any change." WITH "The three 21 December logs are unchanged."
- DELETE "## Models used for each step"

### Reader

1. The Xen build of the VirtIO-GPU server can write replies through a guest memory mapping that no longer exists. Upstream fixed the original failure, but three guest commands can still leave the server with a stale pointer.

2. A guest kernel that skips detaching a resource from its context can cause the server to crash or overwrite unrelated memory. Ordinary Linux guests detach first. No Qubes OS users are affected today because the server isn't shipped yet.

3. The update distinguishes the original bug, demonstrated with real Xen grants on 14 December, from the remaining cases demonstrated in a harness on 21 December. It documents the upstream fix, adds logs and records two other availability bugs. It doesn't change the server.

4. The original proof no longer describes current main. Keeping the two sets of results separate makes clear what upstream fixed and what still needs confirmation on Xen.

5. Where is the adapted harness for the 21 December runs? Without it, I can't reproduce the main result from the published files. I'd also check whether the package status is still current and whether the two unrelated availability findings belong on separate pages.

6. I would have skimmed these sentences:

   - “The drop calls `munmap` and `IOCTL_GNTDEV_UNMAP_GRANT_REF`.”
   - “That was line 119 of `sglist_to_rutabaga_iovecs()` in [`renderer.rs`][renderer].”
   - “That holds for the audited `890f0694` and, by a search of its source, for its newer head `2df70bc8` on 18 December.”
   - “An XXX comment in the code marks the assumption.”
   - “Its 256 entries took 4 KiB of the command.”
   - “By the source, the fork that main pins, `ec9b7409aa7b`, still has the three cross-domain bugs of the [rutabaga_gfx page](../magma-gpu__rutabaga_gfx__cross-domain-guest-commands/README.md).”

7. There's no “Testing and verification” fold here. I'd read the visible results table and open the harness log to check the controls and the distinction between simulated and real Xen grants.
