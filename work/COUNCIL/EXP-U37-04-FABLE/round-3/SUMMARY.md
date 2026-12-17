# Council EXP-U37-04-FABLE, round 3 (mail, freedomofpress/securedrop-workstation), author anthropic/claude-opus-5-5

| critic | state | blocking points | verdict | time |
|---|---|---|---|---|
| cut mail.txt: openai/gpt-6.3-astra | 8 cuts applied, 0 not found | - | - | 40 s |
| reader mail.txt: openai/gpt-6.3-astra | ok | 0 | lead restated | 40 s |

RESULT: clean (0 open reader points)

Next step for the author: take each cut text as your text, restoring only a required fact a cut removed (the security grounds, a behaviour change, the one case a reviewer would assume was tested), and delete the sentences the reader quoted in answer 6 unless they hold such a fact; the AI disclosure sentence always stays. Done: the text is clean.

## mail.txt

Cut text: `/srv/lanes/council/EXP-U37-04-FABLE/round-3/cut-mail.txt` (8 cuts applied, 0 not found in the text).

### Cuts

- REPLACE "The finding is already public, with no embargo." WITH "The finding is public, with no embargo."
- REPLACE "restart begins again from its template, and it has no network." WITH "restart uses its template. It has no network."
- REPLACE "Both runs used a USB gadget emulated in sys-usb that had one storage and" WITH "Both runs used a USB gadget emulated in sys-usb with one storage and"
- REPLACE "The first run was on Qubes OS 4.3.2 in a virtual machine, without a" WITH "I ran the first test in a Qubes OS 4.3.2 VM without a"
- DELETE "The decisive lines:"
- REPLACE "The cost is that multifunction printers with scanner, storage or" WITH "Multifunction printers with scanner, storage or"
- REPLACE "The service handles printer interfaces the same way for sd-printers, but" WITH "As for sd-printers,"
- REPLACE "I'm sending it here because SECURITY.md asks" WITH "SECURITY.md asks"

### Reader

1. This is a security report about SecureDrop Workstation automatically attaching a USB device to the export qube even when it also acts as a keyboard. The reporter demonstrated root access on a test template and confirmed keyboard input on a full installation, but didn't attempt login there.

2. A journalist who plugs in a tampered or substituted export drive can unknowingly give it keyboard access to `sd-devices`, the offline qube that handles exports. The reporter didn't establish whether an attacker could read exported files or capture the drive passphrase.

3. No patch is attached. The proposed fix restricts automatic attachment to devices whose interfaces all belong to the permitted categories for their destination. The reporter tested a similar restriction for storage devices.

4. The service currently makes its decision based on a single matching interface but attaches the entire device. Checking every interface addresses that mismatch while retaining automatic attachment for ordinary storage devices. Multifunction printers may lose automatic attachment.

5. I'd ask which multifunction printers we need to support, how the proposal fits with the confirmation design in #1481, and whether the change has been tested on a workstation provisioned through `sdw-admin`. I'd also want regression coverage for ordinary exports and printing before merging a patch.

6. I would have skimmed these sentences:

   > This is not a regression of 1.9.1: the udev rule that the service replaced matched any interface the same way.

   > The service attached the device to sd-devices.

   > The device was attached whole to sd-devices.

   > The main branch at 047452ae (16 Dec 2026) has the same attach service and Salt states as b7f8edbd55.

   > Models used: finding by Gemini 4 Neon, Gemini 4 Carbon and Claude Opus 5.5, verification and the login run by Claude Opus 5.5, full-install run by Gemini 4 Neon, checked by Claude Opus 5.5, rating review by Gemini 4 Neon and GPT 6.3 Astra, text by Claude Opus 5.5, plan review by GPT 6.3 Astra and Gemini 4 Neon, text review by GPT 6.3 Astra.

7. There is no collapsed “Testing and verification” section in this email. If there were, I'd open it. The distinction between what was demonstrated on the test template and what was demonstrated on the full installation matters to my assessment of the report.
