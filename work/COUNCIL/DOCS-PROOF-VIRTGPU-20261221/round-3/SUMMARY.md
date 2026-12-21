# Council DOCS-PROOF-VIRTGPU-20261221, round 3 (prose, faycalbaklouti/qubes-os-security-lab), author anthropic/claude-opus-5-5

| critic | state | blocking points | verdict | time |
|---|---|---|---|---|
| cut docs.patch: openai/gpt-6.3-astra | 19 cuts applied, 0 not found | - | - | 43 s |
| reader docs.patch: openai/gpt-6.3-astra | ok | 0 | lead restated | 34 s |

RESULT: clean (0 open reader points)

Next step for the author: take each cut text as your text, restoring only a required fact a cut removed (the security grounds, a behaviour change, the one case a reviewer would assume was tested), and delete the sentences the reader quoted in answer 6 unless they hold such a fact; the AI disclosure sentence always stays. Done: the text is clean.

## docs.patch

Cut text: `/srv/lanes/council/DOCS-PROOF-VIRTGPU-20261221/round-3/cut-docs.patch` (19 cuts applied, 0 not found in the text).

### Cuts

- REPLACE "ring replies can go through a guest mapping that is already gone" WITH "ring replies can use a stale guest mapping"
- REPLACE "The reply then crashes the server or lands in whatever the server mapped at that address in the meantime." WITH "The reply then crashes the server or lands in a new mapping at that address."
- REPLACE "Before upstream commit `20d5660e3291`, this happened on every ring attachment." WITH "Before `20d5660e3291`, this happened on every ring attachment."
- DELETE "The three commands are still open."
- REPLACE "The server turns the guest's scatter list into raw pointers for rutabaga_gfx and takes each pointer from a guard." WITH "The server converts the guest's scatter list into raw pointers for rutabaga_gfx, each taken from a guard."
- REPLACE "With the `xen` feature of vm-memory, dropping a guard unmaps the grant." WITH "With vm-memory's `xen` feature, dropping a guard unmaps the grant."
- DELETE "The frontend is no longer part of the reason."
- REPLACE "Package checks on 14 and 18 December found no package of it in the Qubes OS repositories they covered" WITH "Checks on 14 and 18 December found no server package in the Qubes OS repositories checked"
- REPLACE "So the kind will be judged again then." WITH "The classification will then be reassessed."
- REPLACE "The granting qube stands in for the guest and reads its page back afterwards." WITH "The granting qube acts as the guest and reads its page back."
- REPLACE "It keeps the guards with the pointers for as long as the resource exists." WITH "It keeps the guards with the pointers for the resource's lifetime."
- REPLACE "Upstream has the first of these three parts." WITH "Upstream has only the first part."
- REPLACE "The prototype no longer applies to main and isn't proposed for merging." WITH "The prototype no longer applies to main and isn't proposed for merge."
- DELETE "The 21 December results are harness-only."
- REPLACE "The 14 December runs used the server's `Renderer` directly over real grants, because the frontend couldn't drive the server then." WITH "On 14 December the frontend couldn't drive the server, so the runs used `Renderer` directly over real grants."
- REPLACE "Both affect only availability. No security impact was shown." WITH "Both affect only availability. No security impact was demonstrated."
- REPLACE "the open-file limit of the running server in both capset modes." WITH "the server's open-file limit in both capset modes."
- REPLACE "The full script came from the verification session record." WITH "The verification session record supplied the full script."
- DELETE "## Models used for each step"

### Reader

1. The Xen VirtIO-GPU server can write replies through a guest memory mapping that no longer exists. Upstream fixed the original failure, but the revised proof documents three cases that remain on main.

2. A guest kernel that skips the normal context detach can cause the server to crash or overwrite unrelated memory. No Qubes OS users are affected today because the server isn't shipped yet. The ordinary Linux guest driver also avoids this path.

3. The documentation separates the original live Xen results from the newer harness results, explains what upstream fixed and records the remaining failures. It also documents two unrelated availability defects. It doesn't change the server.

4. The upstream fix keeps mappings alive for the resource's lifetime, but a context can retain pointers beyond that lifetime. The prototype accounts for that distinction. The finding stays in the tracker because the server isn't packaged and the remaining cases haven't been confirmed on live Xen.

5. Where is the adapted harness used for the 21 December results? The page explicitly says it isn't included, so readers can't reproduce the central new evidence from this folder. I'd also check whether the package status has changed since 18 December and whether the two availability defects belong on separate proof pages.

6. I would have skimmed these sentences:

   > That was line 119 of `sglist_to_rutabaga_iovecs()` in [`renderer.rs`][renderer].

   > The bare-metal and nested runs give the same results.

   > Nothing in these results depends on timing or memory use, so KSM doesn't affect them.

   > The audit notes cover the other findings.

7. There is no “Testing and verification” fold in this text. The results are already visible, and I'd read the 21 December table and trace. I wouldn't open the older reproduction steps unless I needed to verify the original finding.
