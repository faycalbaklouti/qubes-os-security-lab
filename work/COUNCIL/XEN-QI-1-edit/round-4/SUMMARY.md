# Council XEN-QI-1-edit, round 4 (issue, QubesOS/qubes-issues), author anthropic/claude-opus-5-5

| critic | state | blocking points | verdict | time |
|---|---|---|---|---|
| cut body.md: openai/gpt-6.3-astra | 10 cuts applied, 0 not found | - | - | 37 s |
| reader body.md: openai/gpt-6.3-astra | ok | 0 | lead restated | 34 s |
| cut title.txt: openai/gpt-6.3-astra | 1 cuts applied, 0 not found | - | - | 26 s |
| reader title.txt: openai/gpt-6.3-astra | ok | 0 | lead restated | 28 s |

RESULT: clean (0 open reader points)

Next step for the author: take each cut text as your text, restoring only a required fact a cut removed (the security grounds, a behaviour change, the one case a reviewer would assume was tested), and delete the sentences the reader quoted in answer 6 unless they hold such a fact; the AI disclosure sentence always stays. Done: the text is clean.

## body.md

Cut text: `/srv/lanes/council/XEN-QI-1-edit/round-4/cut-body.md` (10 cuts applied, 0 not found in the text).

### Cuts

- REPLACE "R4.3: `xen-hypervisor-4.19.6-9.fc41` from the current repository has the bug (the live run used `4.19.6-6.fc41`)." WITH "Qubes OS 4.3: affected `xen-hypervisor-4.19.6-9.fc41` (current repository), tested `4.19.6-6.fc41`."
- REPLACE "That qube can then read and write the page after Xen gives it to another qube." WITH "The qube keeps read-write access after Xen gives the page to another qube."
- REPLACE "The attacker controls the device-model calls that the stub domain may make against its own HVM qube, and no Qubes boot option or XSM rule blocks them." WITH "The attacker controls the stub domain's permitted device-model calls against its own HVM qube. No Qubes boot option or XSM rule blocks them."
- REPLACE "Default installs run two such stub domains, `sys-net-dm` and `sys-usb-dm`." WITH "Default installs run `sys-net-dm` and `sys-usb-dm`."
- REPLACE "The traces run `m501_remote` and `test_11325`." WITH "Test programs: `m501_remote` and `test_11325`."
- REPLACE "After: patched Xen, no stale mapping, sys-net and sys-usb still working (trace 33, decisive lines)" WITH "After: no stale mapping with patched Xen (trace 33)"
- REPLACE "As of 21 Dec 2026, Xen has no fix or XSA for this bug (latest XSA: XSA-552, 15 Dec)." WITH "As of 21 Dec 2026, Xen has no fix or XSA for this bug (latest: XSA-552, 15 Dec)."
- REPLACE "without checking whether it's still allocated" WITH "without checking that it's allocated"
- REPLACE "Qubes OS closed QubesOS/qubes-vmm-xen#227 on 10 Dec and will apply the official fix when available." WITH "It closed QubesOS/qubes-vmm-xen#227 on 10 Dec and will apply the official fix when available."
- REPLACE "The bug was reported to security@xenproject.org on 2 Dec. The 10 Dec follow-up included a boot-tested patch. A second follow-up went out on 21 Dec. As of 21 Dec, there was no reply to the report or either follow-up." WITH "Reported to security@xenproject.org on 2 Dec, with follow-ups on 10 Dec (including a boot-tested patch) and 21 Dec. None had received a reply as of 21 Dec."

### Reader

1. A compromised QEMU stub domain can leave its HVM qube with read-write access to memory Xen has reassigned to another qube. The report demonstrates a cross-qube memory overwrite on Qubes OS 4.3.2 and tracks the lack of an upstream Xen fix.

2. Users running HVM qubes, including `sys-net` and `sys-usb` on default installations, risk losing isolation between qubes if an attacker compromises the corresponding QEMU stub domain. The initial QEMU compromise wasn't demonstrated. The dom0 code execution demonstration required a test helper.

3. The linked Xen 4.19.6 patch prevents the stale mapping in the tested cases. The exact implementation is not stated. Neither Xen nor Qubes has incorporated the fix.

4. The HVM qube must lose access to the page before Xen can safely reuse it. Why the patch takes its particular approach is not stated. Qubes plans to wait for the official upstream fix.

5. I'd ask whether the result has been reproduced on `4.19.6-9.fc41`, rather than inferred from the source. I'd also check how the patch relates to #11435 and whether an upstream maintainer has agreed to take ownership of the fix.

6. I would have skimmed these sentences:

   > Affected revisions: staging 4d908c5ec8 (18 Dec), stable-4.19 f671f965a5, stable-4.20 fd2ecf4e2b and stable-4.22 59e7e39179.

   > Commit 1c07278d90 (11 Dec) only rejects special pages in `guest_remove_page()`.

   > Commit fefe9682f9 (10 Dec) only adds a mapped-page check to `ioreq_send()`.

   > See xen.git staging, `AGENTS.md` section 5.1.

   > Written with AI assistance: AI analysed the bug, ran the live tests and wrote the patch, and Claude Opus 5.5 wrote this text, which GPT 6.3 Astra reviewed.

7. There is no “Testing and verification” section. I would open both trace folds to check the evidence for the cross-qube overwrite and confirm that the patched run exercised the same conditions.

## title.txt

Cut text: `/srv/lanes/council/XEN-QI-1-edit/round-4/cut-title.txt` (1 cuts applied, 0 not found in the text).

### Cuts

- REPLACE "stub domain" WITH "stubdomain"

### Reader

1. A compromised stubdomain can retain access to a memory page after it’s freed. If another qube gets that page, the stubdomain can access memory belonging to that qube.

2. Memory isolation breaks for other qubes whose memory remains accessible to the compromised stubdomain. Which configurations are affected is not stated.

3. Not stated.

4. Not stated.

5. Which Qubes OS and Xen versions are affected? Was access to another qube’s memory demonstrated on a live system? Does the proposed fix prevent stale mappings without breaking normal device emulation?

6. None. I read the entire title.

7. Yes. I’d want to see evidence of cross-qube memory access, rather than just a mapping that survives page release. No testing section is visible in the supplied text.
