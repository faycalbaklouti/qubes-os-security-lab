# Round 12 (15 December 2026, 22:59 UTC): responses

## What happened in this round

`council.py` ran GPT 6.3 Astra (152 s, 3 blocking and 11 non-blocking points) and Gemini 4 Carbon (771 s, no blocking and 9 non-blocking points, "ready after the non-blocking changes"). Gemini 4 Neon ended after 424 s without an answer (a 1-byte file) and counts as not done. The round is blocking: two valid critiques from two families, 3 blocking points, all from GPT. Every point is answered below.

The answers and revisions were written by Claude Opus 5.5 (writer gate of 21:10:56 UTC, rule of 15 December). `git diff --shortstat` against the round-12 input: page 26 insertions and 22 deletions, record unchanged. The page diff against the tracker base went from 1743 insertions and 486 deletions to 1747 and 486: the new note at the start of 21.2's Workaround and the paragraph split of its Layer 2. `check.py`: all 85 original blocks unchanged and in their sections, 38 new blocks, no link target dropped, no anchor unresolved, 71 old inline strings gone, as before. `style-check`: 0 FAIL, 1 WARN (S6 on the `Models used:` line). `render_md.py --check`: 0 errors. Tables at 390 px: none scrolls sideways.

Both critics confirmed the inventory of round 11: 28 fenced blocks and the inline commands at lines 923 and 2070.

## GPT 6.3 Astra

### Blocking

1. Section 8 and 21.2 used together. Accepted. The start of section 8 now says: "In both cases, apply layer 1 of this section and skip layer 1 of 21.2. Follow 21.2 for layer 2, its Verify part and the removal of its file. The Undo part of this section then covers layer 1, including the `ipv6` feature." Section 8's Layer 2 points back there ("as the start of this section explains"), and 21.2's Workaround starts with "If you came from section 8 and applied its layer 1, skip layer 1 here."
2. 21.2, the name of the tunnel interface. Accepted. 21.2's Workaround now begins: "First, while the VPN qube runs with the tunnel connected, note the kernel name of the tunnel interface, as `ip link` shows it there. Layer 2 needs that name." Layer 2 says "Set `VPN_IF` in the file to the name of the tunnel interface that you noted." The record says that no tunnel was installed in the test, so this step is not claimed as tested.
3. 24.1 Verify. Accepted, from the same source as 23.2: "At the end of the workaround, the `qubesdb-read` command must print `0`. It may also print `Failed to read` and exit with status 2, which means that the entry doesn't exist. Check the status with `echo $?` right after it. The result is inconclusive after any other error." (`client/qubesdb-cmd.c`, `sources-round-11.md`.)

### Non-blocking

1. The inventory. Kept in the review record only.
2. Section 3, the wording. Fixed: "run the two commands of check 2 on their own for each restored qube: `qvm-tags <vm> list` and `qvm-features <vm> tag-created-vm-with`."
3. Section 11, `qubes.Gpg2`. Fixed: "If both searches print nothing and no error, neither directory has a rule for the service `qubes.Gpg` itself, and the old policy file printed nothing."
4. One convention for empty and unset features. Fixed where a value is written down or put back. Section 2: "No output with exit status 1 means that the feature isn't set, and an empty line with status 0 means an empty value." and in its Undo "with `''` for an empty value". 18.2 and 23.2 name the same two cases and the `''`, and 18.3 now says that the loop "shows an empty field both for a feature that isn't set and for one set to an empty value". (`qvm_features.py` lines 82 to 87.)
5. Section 8, "the ground truth". Fixed: "Terminal 1 decides whether the test traffic escaped."
6. 18.7. Fixed: "The block hides error messages, so it also prints nothing if it can't read either file."
7. 0D and 0E, the old patches. Fixed, one proposition per sentence: "We only checked that they apply to copies of the source. We never built or booted them." The page speaks of the audit as "we" elsewhere, so that stays.
8. 21.1 and 21.2, `sys-firewall` and the order. Fixed: "If `sys-firewall` shares that template or disposable template, it may load the file too." In 21.2 the paragraph on which qubes a location reaches now comes before the steps that install the file. For `custom-persist`, both sections add "For a named disposable, that is the template of its disposable template."
9. 23.2, `echo $?`. Fixed: "It should now print `Failed to read /qubes-timezone`, and `echo $?` right after it should show 2."
10. Section 8, "Step 1 is the test, Step 2 the workaround and Step 3 the check". Cut.
11. The record's lead. Kept. Its first sentence says the settings went back "after the undo steps that the workarounds page now gives", and its third sentence says how the first try of section 4 went wrong and what the page now says instead. So the reader doesn't have to reconcile it later in the record. The critic of round 9 asked to keep this qualification in the lead.
12. The disclosure lines. Kept. They name Gemini 4 Carbon for its completed reviews (rounds 1, 6, 7, 10 and 12), not for its timeouts.

### Choice

As the critic chose: the per-qube file for an ordinary VPN app qube, the disposable template for a named disposable, and the template's `/etc` directory with `custom-persist`.

## Gemini 4 Carbon

### Non-blocking

1. 18.3, the loop against the single read. Fixed, as GPT's point 4.
2. Section 3, `set-created-guivm`. Fixed: "If the feature isn't set, it prints nothing and exits with status 1."
3. 10.1, an empty `max=`. Fixed: "An empty `max=` is normal for a template without a maximum of its own, but a failed read shows it too."
4. 21.1 and 21.2, `custom-persist` in a named disposable. Fixed: the `/etc` location applies "in any case", and for a named disposable it is the template of its disposable template.
5. Section 8, the order, and 23.2. Fixed. Section 8's Layer 2 now names the named-disposable case before it says to start `sys-vpn`. 23.2's Verify now also names `sys-whonix` for the gateway template, and says where the test result comes from: "Our undo test printed the same in a qube based on the Fedora template that stood in for the Whonix ones."
6. to 9. The inventory, the structure, the style and the trade-offs: kept, as the critic asks.

## Gemini 4 Neon

No answer: the critic ended after 424 s with an empty result, so it counts as not done.
