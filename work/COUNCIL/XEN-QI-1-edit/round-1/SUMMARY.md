# Council XEN-QI-1-edit, round 1 (issue, QubesOS/qubes-issues), author anthropic/claude-opus-5-5

| critic | state | blocking points | verdict | time |
|---|---|---|---|---|
| cut body.md: openai/gpt-6.3-astra | 13 cuts applied, 0 not found | - | - | 55 s |
| reader body.md: openai/gpt-6.3-astra | ok | 0 | lead restated | 33 s |
| cut title.txt: openai/gpt-6.3-astra | 0 cuts applied, 0 not found | - | - | 25 s |
| reader title.txt: openai/gpt-6.3-astra | ok | 0 | lead restated | 29 s |

RESULT: clean (0 open reader points)

Next step for the author: take each cut text as your text, restoring only a required fact a cut removed (the security grounds, a behaviour change, the one case a reviewer would assume was tested), and delete the sentences the reader quoted in answer 6 unless they hold such a fact; the AI disclosure sentence always stays. Done: the text is clean.

## body.md

Cut text: `/srv/lanes/council/XEN-QI-1-edit/round-1/cut-body.md` (13 cuts applied, 0 not found in the text).

### Cuts

- REPLACE "The attack first needs a QEMU compromise inside the stub domain, which wasn't demonstrated." WITH "The required QEMU compromise in the stub domain wasn't demonstrated."
- REPLACE "This was shown live on Qubes OS 4.3.2 with the shipped Xen: `sys-usb` read and overwrote a marker in the memory of `sys-net`." WITH "On Qubes OS 4.3.2 with the shipped Xen, `sys-usb` read and overwrote a marker in `sys-net`'s memory."
- REPLACE "This breaks the stub-domain containment that Qubes OS relies on for HVM qubes." WITH "This breaks Qubes OS stub-domain containment for HVM qubes."
- REPLACE "The proof is in the [advisory]" WITH "See the [advisory]"
- REPLACE "and in two traces from live runs on Qubes OS 4.3.2 under KVM:" WITH "and two live traces from Qubes OS 4.3.2 under KVM:"
- REPLACE "Once Xen frees the legacy ioreq page, the HVM qube no longer has it mapped." WITH "The HVM qube loses the mapping when Xen frees the legacy ioreq page."
- REPLACE "Xen hasn't fixed this as of 21 Dec 2026, and there is no XSA for it (the newest is XSA-552 of 15 Dec)." WITH "As of 21 Dec 2026, Xen has no fix or XSA for this bug (latest XSA: XSA-552, 15 Dec)."
- REPLACE "without checking that the page is still allocated." WITH "without checking whether it's still allocated."
- REPLACE "`ioreq_server_get_info()` also still maps a legacy page on a server that is already enabled." WITH "`ioreq_server_get_info()` still maps a legacy page on an already enabled server."
- REPLACE "This holds in staging at 4d908c5ec8 (18 Dec) and on stable-4.19 at f671f965a5, stable-4.20 at fd2ecf4e2b and stable-4.22 at 59e7e39179." WITH "Affected revisions: staging 4d908c5ec8 (18 Dec), stable-4.19 f671f965a5, stable-4.20 fd2ecf4e2b and stable-4.22 59e7e39179."
- REPLACE "That rule is in section 5.1 of `AGENTS.md` in xen.git staging." WITH "See xen.git staging, `AGENTS.md` section 5.1."
- REPLACE "because it has no Signed-off-by from a real person" WITH "because it lacks a real person's Signed-off-by"
- REPLACE "Neither the security team nor xen-devel has answered as of 21 Dec." WITH "As of 21 Dec, neither has replied."

### Reader

1. This reports a Xen memory isolation bug that lets a compromised stub domain leave its HVM qube with access to memory Xen has reassigned to another qube. The live test demonstrated cross-qube reads and writes, but not the initial QEMU compromise or unassisted dom0 code execution.

2. Qubes OS 4.3 users running HVM qubes with stub domains are affected, including default installations with `sys-net` and `sys-usb`. If an attacker compromises QEMU in a stub domain, another qube's memory can become readable and writable. The report says R4.4 development has the same code.

3. Not stated. The report links a tested Xen patch but doesn't explain how it prevents the stale mapping.

4. Not stated for the patch itself. Qubes plans to wait for an official Xen fix, and Xen can't accept the linked patch without a real person's sign-off.

5. I'd check whether the patched Xen prevents the stale mapping, whether normal HVM startup and device emulation still work, and whether the result holds on the current R4.3 package. I'd also ask who will pursue an upstream fix given the lack of a response and the sign-off restriction.

6. I would have skimmed or skipped these sentences:

   - “This breaks Qubes OS stub-domain containment for HVM qubes.”
   - “The traces run `m501_remote` and `test_11325`.”
   - “Affected revisions: staging 4d908c5ec8 (18 Dec), stable-4.19 f671f965a5, stable-4.20 fd2ecf4e2b and stable-4.22 59e7e39179.”
   - “Commit 1c07278d90 (11 Dec) only rejects special pages in `guest_remove_page()`.”
   - “Commit fefe9682f9 (10 Dec) only adds a mapped-page check to `ioreq_send()`.”
   - “See xen.git staging, `AGENTS.md` section 5.1.”
   - “Written with AI assistance: AI analysed the bug, ran the live tests and wrote the patch, and Claude Opus 5.5 wrote this text, which GPT 6.3 Astra reviewed.”

7. Yes, but there is no “Testing and verification” section in the rendered text. I'd open the linked before-and-after traces to check what the patch actually prevented and which results required help from dom0.

## title.txt

Cut text: `/srv/lanes/council/XEN-QI-1-edit/round-1/cut-title.txt` (0 cuts applied, 0 not found in the text).

### Cuts

- none

### Reader

1. A compromised stub domain can retain access to a memory page after it’s freed. This could let it access memory belonging to other qubes.

2. Other qubes lose memory isolation from the compromised stub domain. The affected configurations are not stated.

3. Not stated.

4. Not stated.

5. Which Qubes and Xen versions are affected? Was access to another qube’s memory demonstrated on a live system? Does the fix prevent stale mappings without breaking normal stub domain operation?

6. None.

7. Yes. I’d want to see whether cross-qube memory access was demonstrated, rather than inferred from the stale mapping. No testing section is visible in the supplied text.
