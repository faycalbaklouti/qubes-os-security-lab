# Council DOCS-REFRESH-20261218-0912, round 3 (prose, faycalbaklouti/qubes-os-security-lab), author anthropic/claude-opus-5-5

| critic | state | blocking points | verdict | time |
|---|---|---|---|---|
| cut docs.patch: openai/gpt-6.3-astra | 7 cuts applied, 0 not found | - | - | 53 s |
| reader docs.patch: openai/gpt-6.3-astra | ok | 0 | lead restated | 67 s |

RESULT: clean (0 open reader points)

Next step for the author: take each cut text as your text, restoring only a required fact a cut removed (the security grounds, a behaviour change, the one case a reviewer would assume was tested), and delete the sentences the reader quoted in answer 6 unless they hold such a fact; the AI disclosure sentence always stays. Done: the text is clean.

## docs.patch

Cut text: `/srv/lanes/council/DOCS-REFRESH-20261218-0912/round-3/cut-docs.patch` (7 cuts applied, 0 not found in the text).

### Cuts

- REPLACE "It was filed on 12 December as an issue with the patch linked." WITH "It was filed on 12 December with a link to the patch."
- REPLACE "The bug report went to the Xen security team on 17 December 2026, and there is no reply yet." WITH "The bug report went to the Xen security team on 17 December 2026. No reply yet."
- REPLACE "The report went to <email> on 17 December 2026, and there is no reply yet." WITH "The report went there on 17 December 2026. No reply yet."
- REPLACE "A compromised hub agent can clone a project lead and open the firewall of the clone, on the net qube of the lead." WITH "A compromised hub agent can clone a project lead and open the clone's firewall on the lead's net qube."
- REPLACE "Unlike the patch above, it leaves the wrapper unchanged, so sops can no longer encrypt through the wrapper, while decryption keeps working" WITH "Unlike the patch above, it leaves the wrapper unchanged, so sops can decrypt but no longer encrypt through it"
- REPLACE "With builds of both pull requests, the test that switches a running HVM with an emulated network card passed, and it failed on stock packages" WITH "The test that switches a running HVM with an emulated network card passed with builds of both pull requests and failed on stock packages"
- DELETE "The fwupd fix went out as the pull request [fwupd/fwupd#11617][pr11617] on 17 December 2026."

### Reader

1. This refreshes the Qubes OS 4.3.2 security lab’s documentation through 18 December 2026. It covers two more official security bulletins, newly reported findings, updated workarounds and additional tests on AMD hardware.

2. Users checking whether their systems are protected could follow outdated advice. In particular, GUI daemon 4.3.20 still lets a qube obscure its title and most of its colored frame. The old documentation also lists several fixes as pending after they were merged and several reports as unsent after they were filed.

3. It adds QSB-131 and QSB-132, updates the package versions and restart instructions, expands the advisory indexes and records upstream decisions. It also documents the results of testing eager FPU switching on a Ryzen 7 9700X.

4. The documentation distinguishes fixes available through normal updates from those still in testing or awaiting upstream review. It keeps existing filenames to preserve links and distinguishes live hardware results from emulation and source review.

5. I’d check three things before merging:
   - Does the QSB-132 self-check correctly account for users running a separate GUI domain? It declares the fix effective based on the dom0 package and login session.
   - The README describes the original HVM networking fix refusing a live network change, while the workaround page says the replacement successfully switches the running HVM. Which behavior should users expect from the proposed fix?
   - What supports the statement that almost nobody uses the affected `qubes-salt-config` setup? The non-default configuration and existing access rights already explain the lower rating.

6. I would have skipped these sentences:
   - “That day the audit reported 12 more findings to community projects, the Xen and SecureDrop security teams, the SeaBIOS list and the igb maintainers.”
   - “Nine more reports reached folder 02 that day too, 83 to 90 with two numbered 87, and folder 04 gained six, 05 to 10.”
   - “Three of the pages are about qubes-mcp, version 1.2.0.”
   - “A second AI model judged each finding from the recorded output alone.”

7. There’s no “Testing and verification” section in the supplied text. I would open the linked AMD test and performance records to check the scope of the claims, and the replacement HVM networking test to resolve the discrepancy above.
