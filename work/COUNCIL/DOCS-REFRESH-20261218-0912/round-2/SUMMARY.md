# Council DOCS-REFRESH-20261218-0912, round 2 (prose, faycalbaklouti/qubes-os-security-lab), author anthropic/claude-opus-5-5

| critic | state | blocking points | verdict | time |
|---|---|---|---|---|
| cut docs.patch: openai/gpt-6.3-astra | 12 cuts applied, 0 not found | - | - | 100 s |
| reader docs.patch: openai/gpt-6.3-astra | ok | 0 | lead restated | 70 s |

RESULT: clean (0 open reader points)

Next step for the author: take each cut text as your text, restoring only a required fact a cut removed (the security grounds, a behaviour change, the one case a reviewer would assume was tested), and delete the sentences the reader quoted in answer 6 unless they hold such a fact; the AI disclosure sentence always stays. Done: the text is clean.

## docs.patch

Cut text: `/srv/lanes/council/DOCS-REFRESH-20261218-0912/round-2/cut-docs.patch` (12 cuts applied, 0 not found in the text).

### Cuts

- REPLACE "XSA-552 credits an automated scan run by AMD." WITH "XSA-552 credits AMD's automated scan."
- REPLACE "That day the audit reported 12 more findings" WITH "The audit reported 12 more findings"
- REPLACE "Nine more reports reached folder `02` that day too, 83 to 90 with two numbered 87, and folder `04` gained six, 05 to 10." WITH "Folder `02` gained nine more reports (83 to 90, with two numbered 87) and folder `04` gained six (05 to 10)."
- REPLACE "Three are about issues reported from this audit, QSB-128, QSB-127 and QSB-132, and a fourth, QSB-129, fixes two bugs described here." WITH "QSB-128, QSB-127 and QSB-132 cover issues this audit reported. QSB-129 fixes two bugs described here."
- REPLACE "In the runs with the fix, `zpool import` listed and imported none of the pools that the test qubes wrote" WITH "In tests with the fix, `zpool import` neither listed nor imported any pool the test qubes wrote"
- REPLACE "Three of the pages are about" WITH "Three pages cover"
- REPLACE "The package that Qubes OS 4.3.2 ships refuses it." WITH "The package in Qubes OS 4.3.2 refuses it."
- REPLACE "Earlier findings in community projects are in folder `02` and on the audit pages that the folder 04 index links." WITH "Earlier community findings are in folder `02` and on the audit pages linked from that index."
- REPLACE "On 18 December 2026 the dom0 package of that version was in the stable `current` repository, so a normal update installs it." WITH "On 18 December 2026 the stable `current` repository had 4.3.20 for dom0, so a normal update installs it."
- REPLACE "On 4.3.2, values of 3,072 bytes and more gave an error on a running qube and were stored anyway, and a halted qube with a 4,096-byte value failed to start." WITH "On 4.3.2, values of 3,072 bytes or more were stored despite an error on a running qube. A halted qube with a 4,096-byte value failed to start."
- REPLACE "The report of the USB finding went to" WITH "The USB report went to"
- REPLACE "Its cost on AMD, where the Qubes default would change, was unmeasured when this review was written." WITH "At review time, its cost on AMD, where the Qubes default would change, was unmeasured."

### Reader

1. This brings the Qubes OS 4.3.2 security audit up to date as of 18 December 2026. It covers two more official security bulletins, new findings, additional hardware tests and the status of fixes sent upstream.

2. Users following the previous update instructions could think they were protected while still missing the fixes in QSB-131 and QSB-132. The advisory lists also lagged behind the reports, fixes and test results.

3. It updates the required package versions, repository availability, restart instructions and workarounds. It also updates the advisory indexes and individual reports, adds the AMD test results and distinguishes fixes that have shipped from those still under review or in testing.

4. Readers need to know whether a finding affects their setup, whether an official update fixes it and what to do until that update arrives. Keeping the existing advisory filenames preserves links even when a finding's rating changes.

5. I would check three things before merging:
   - Do the package versions, repository availability and restart instructions agree with the official bulletins, including for users with a separate GUI qube?
   - The HVM networking entry describes a fix that refuses a live change, but the replacement PRs take a different approach. Does the linked proof cover those PRs or only the original fix?
   - Does the broad claim that Qubes blocks every cross-domain CPU attack covered by a Xen advisory hold for every supported CPU under the stated conditions? The new AMD measurements cover one Zen 5 machine.

6. I skimmed these sentences:

   > The audit reported 12 more findings to community projects, the Xen and SecureDrop security teams, the SeaBIOS list and the igb maintainers.

   > That evening it filed #11422, #11423 and #11424, and sent the fixes qubes-app-linux-split-gpg#125, fwupd/fwupd#11617 and qubes-zfs#5.

   > Folder `02` gained nine more reports (83 to 90, with two numbered 87) and folder `04` gained six (05 to 10).

   > On 15 December 2026 the qubes-mcp repository had no issue or pull request about this, and its `main` branch was still version 1.2.0.

   That last sentence appears in three advisories.

   > Five reports were added on 15 December: 67-LOW, 67-MEDIUM-OPTIN, 69-LOW-OPTIN, 75-LOW and 76-MEDIUM-OPTIN.

   > Sixteen more were added on 16 December: 66-MEDIUM, 77-LOW, 78-LOW, 79-LOW-UPSTREAM, 80-HIGH-UPSTREAM, 81-HIGH-UPSTREAM, 82-LOW-OPTIN-UPSTREAM, 83-MEDIUM, 84-LOW-OPTIN, 85-MEDIUM, 86-LOW, 87-LOW, 87-MEDIUM-OPTIN, 88-LOW-OPTIN, 89-LOW-OPTIN and 90-MEDIUM-OPTIN.

   > At review time, its cost on AMD, where the Qubes default would change, was unmeasured.

7. Yes, but I couldn't find a section titled “Testing and verification” in the supplied text. I'd open it to check how the package availability was verified and whether the new AMD measurements support the performance claim.
