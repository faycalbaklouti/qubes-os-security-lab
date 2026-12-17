1. This is a security report about SecureDrop Workstation automatically attaching an entire USB device when just one of its functions is storage. The author demonstrated keyboard input on a full development installation and root access on a separately provisioned test template.

2. A journalist who plugs in a tampered or swapped export drive could unknowingly give a keyboard access to the offline qube that handles their exports. The report does not establish that an attacker actually read exported files or captured a passphrase.

3. There's no patch to merge. The author proposes checking every interface before automatically attaching a device. A similar change rejected the mixed storage and keyboard device while still accepting ordinary storage.

4. The service attaches the whole device, so checking only one interface is insufficient. The proposed approach keeps ordinary storage attachment automatic, at the cost of potentially excluding legitimate multifunction printers.

5. I'd ask which supported printers would lose automatic attachment, whether the proposed behavior fits the design in #1481, and how closely the development installation matches a production installation. I'd also want the evidence to distinguish clearly between demonstrated keyboard input and demonstrated root access.

6. I would have skimmed these sentences:

   > The links are at the end.

   > That is a Qubes bug, tracked separately.

   > The choice is yours.

   > Models used: finding by Gemini 4 Neon, Gemini 4 Carbon and Claude Opus 5.5, verification and the login run by Claude Opus 5.5, full-install run by Gemini 4 Neon, checked by Claude Opus 5.5, rating review by Gemini 4 Neon and GPT 6.3 Astra, text by Claude Opus 5.5, text review by GPT 6.3 Astra and Gemini 4 Neon.

   > Written with AI assistance.

7. There is no collapsed “Testing and verification” section in this email. I'd open the full-install proof link first because the distinction between what happened on the test template and what happened on the full installation matters to the assessment.
