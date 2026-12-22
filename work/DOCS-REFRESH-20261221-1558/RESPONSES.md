# Council responses, DOCS-REFRESH-20261221-1558

## Round 1 (cut and reader: openai/gpt-6.3-astra; result clean)

Cuts taken as written: "Six went to...", the threat-model sentence split in two, the #11325 description sentence, the SecureDrop export sentence, the vPIC "later runs" sentence, "closed it as not planned that day", the 11434 folder-README sentence, the three UPSTREAM-STATUS "opened and closed" sentences, "micahflee merged it", and the two dom0 logs sentence.

Cuts declined, each with its reason:
- "closed six as not planned" drops "of the nine". The count of nine is the referent, so I kept "of the nine".
- "The findings and proofs stay here" loses which tracker is meant. I kept "stay in this tracker".
- "such as `sys-net`" drops `sys-usb` and Windows qubes. Those are the default and common two-vCPU HVM qubes, so they say who is affected. I kept the list.
- "Only the Qubes OS source was checked" changes the meaning (it reads as if only Qubes was checked). I kept "Qubes OS itself was checked only in the source".
- The rewrite of the UPSTREAM-STATUS lead and the deletion of "For Qubes OS this is a denial of service" / "(for Qubes OS a denial of service)" touch base-text sentences this refresh did not change. They also remove the impact framing the claim bar asks for. Both are left unchanged.

Reader points:
- "That afternoon" was ambiguous after a sentence ending on 12 December. It is now "Later that day", and the section heading gives 21 December.
- The SecureDrop proof opened with "On main" describing a failure. It now says "On main before the fix".
- The directory link for the dom0 logs is deliberate. The log's file name holds a lab qube name, which the style check rejects (FAIL internal), and files can't be renamed (permalinks). The sentence says which file holds the run.
- The skimmable sentences the reader listed are kept. "The RFC stays the place for the fix" says where the fix lives. The "Twelve more GitHub checks" sentence is the page's freshness stamp. Each one carries a fact.
- Testing fold: these are tracker documents, not PR bodies, so they have no testing fold. The evidence sits behind the proof links.

## Round 2 (cut and reader: openai/gpt-6.3-astra; result clean, 0 open reader points)

Cuts taken: the 45-MEDIUM #11438 sentence ("On 21 December 2026 the audit opened and closed ...") and "The fix remains in the RFC."

Cuts declined (repeats of round 1, same reasons): "closed six" without "of the nine", "stay here", dropping `sys-usb` and Windows qubes, "Only the Qubes OS source was checked", the UPSTREAM-STATUS lead and closing sentence rewrites, and the deletions of the denial-of-service framing (base text, needed by the claim bar). Also declined:
- "The Qubes OS threat model excludes denial of service": it is equivalent to the current wording, which round 1 already shortened, so I left it.
- The #11325 rewrite "As of 21 December, #11325 covers..." reads as if the issue itself changed scope. I kept the round-1 wording, which says the description was updated.
- Deleting ", as with `USB DISK`": the example is the concrete label readers recognise from the PR, so I kept it.
- The three 2071 proof README rewrites ("PR #2071 addresses", "After deeplow requested changes", "approved it ... manually") touch base sentences this refresh did not change, so I left them.

The last round is clean, so the item is done.
