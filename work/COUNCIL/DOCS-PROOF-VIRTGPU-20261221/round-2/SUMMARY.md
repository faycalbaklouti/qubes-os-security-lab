# Council DOCS-PROOF-VIRTGPU-20261221, round 2 (prose, faycalbaklouti/qubes-os-security-lab), author anthropic/claude-opus-5-5

| critic | state | blocking points | verdict | time |
|---|---|---|---|---|
| cut docs.patch: openai/gpt-6.3-astra | 20 cuts applied, 0 not found | - | - | 40 s |
| reader docs.patch: openai/gpt-6.3-astra | ok | 0 | lead restated | 31 s |

RESULT: clean (0 open reader points)

Next step for the author: take each cut text as your text, restoring only a required fact a cut removed (the security grounds, a behaviour change, the one case a reviewer would assume was tested), and delete the sentences the reader quoted in answer 6 unless they hold such a fact; the AI disclosure sentence always stays. Done: the text is clean.

## docs.patch

Cut text: `/srv/lanes/council/DOCS-PROOF-VIRTGPU-20261221/round-2/cut-docs.patch` (20 cuts applied, 0 not found in the text).

### Cuts

- REPLACE "ring replies can go through a guest mapping that is already gone" WITH "ring replies can use an unmapped guest page"
- REPLACE "Until upstream commit `20d5660e3291`, this happened to every ring page as soon as it was attached." WITH "Before `20d5660e3291`, this happened on every ring attachment."
- REPLACE "On main at `5b5ebc7c0740`, checked on 21 December, a harness shows that" WITH "On 21 December, a harness showed that on `5b5ebc7c0740`"
- REPLACE "bug, `[bug:low]`, tracker only. Not a security issue today, because no Qubes OS package ships the server (see below)." WITH "`[bug:low]`, tracker only. No Qubes OS package ships the server."
- REPLACE "Not sent. The prototype in `prototype-fix/` was written for `b81683f9b12d`." WITH "Not sent. `prototype-fix/` targets `b81683f9b12d`."
- DELETE "The frontend is no longer part of the reason."
- REPLACE "That holds for the audited `890f0694` and, by a search of its source, for its newer head `2df70bc8` on 18 December." WITH "This held at `890f0694` and, by source inspection, at `2df70bc8` on 18 December."
- REPLACE "So the kind will be judged again then." WITH "Reassess the classification then."
- REPLACE "The first row shows that `20d5660e3291` fixed the case of the 14 December runs." WITH "The control confirms that `20d5660e3291` fixed the original case."
- REPLACE "The last row is the order the Linux driver uses." WITH "The last row follows the Linux driver’s order."
- REPLACE "The mapping qube runs the server's real `Renderer` over `/dev/xen/gntdev`, set up as qubes-vhost-frontend sets it up." WITH "The mapping qube runs the server's real `Renderer` over `/dev/xen/gntdev` with the qubes-vhost-frontend setup."
- REPLACE "The harness ran ten times: five steps, each with and without reuse" WITH "Ten runs covered five steps with and without reuse"
- REPLACE "The prototype no longer applies to main, and it isn't a proposed patch." WITH "The prototype no longer applies to main and isn't proposed for merging."
- REPLACE "The 21 December results come from the harness only." WITH "The 21 December results are harness-only."
- REPLACE "It is known from the source only." WITH "Source inspection only."
- REPLACE "## Two code notes from the same review" WITH "## Two other findings"
- REPLACE "Both defects found on main on 21 December affect only availability. No security impact was shown." WITH "Both defects on main affect only availability. No security impact was shown."
- REPLACE "The logs of 14 December are unchanged apart from these replacements:" WITH "The only changes to the 14 December logs were:"
- REPLACE "The two qubes of each run are named `granter` and `mapper` by their role, and the qube name of the dropped attempt is `test-qube`." WITH "The qubes are named `granter` and `mapper` by role, and `test-qube` in the dropped attempt."
- DELETE "## Models used for each step"

### Reader

1. This updates the proof page for a guest-memory lifetime bug in the Xen VirtIO-GPU server. Upstream fixed the original failure, but three guest commands can still leave a context writing through an invalid pointer. The new results come from a harness, not a live Xen run.

2. A guest kernel that skips the normal context detach can cause the server to crash or overwrite unrelated memory. The documented Xen setup runs the server in dom0. No current Qubes OS user is affected because the server hasn't shipped.

3. The documentation distinguishes the original live results from the remaining failures on main, explains what upstream fixed, and adds logs for the new tests. It also records two unrelated availability problems. It doesn't change the server.

4. The distinction matters because the old prototype no longer applies to main, and the live tests don't establish that the remaining failures occur on the current code. The finding stays in the tracker pending a packaged Xen preview and live confirmation.

5. I'd ask for the adapted harness used on 21 December. Without it, I can't reproduce the new results from this folder. I'd also check whether the 18 December package search still supports the statement that nobody is affected today, and whether the two unrelated findings belong on separate pages.

6. I would have skimmed these sentences:

   > The drop calls `munmap` and `IOCTL_GNTDEV_UNMAP_GRANT_REF`.

   > That was line 119 of `sglist_to_rutabaga_iovecs()` in [`renderer.rs`][renderer].

   > The qube kernel is `6.18.66-2.qubes.fc41`, and both PVH qubes use `fedora-44-xfce`.

   > Nothing in these results depends on timing or memory use, so KSM doesn't affect them.

   > By the source, the fork that main pins, `ec9b7409aa7b`, still has the three cross-domain bugs of the [rutabaga_gfx page](../magma-gpu__rutabaga_gfx__cross-domain-guest-commands/README.md).

7. There's no “Testing and verification” section to open. The visible results table already answers my first question about what still fails. I'd open the harness log to check the controls and the distinction between a crash and a write into reused memory.
