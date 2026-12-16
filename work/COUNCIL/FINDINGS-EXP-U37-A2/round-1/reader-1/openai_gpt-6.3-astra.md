1. This documents an audit of SecureDrop Workstation on Qubes OS 4.3.2. The main finding is that a USB drive with a keyboard function gained root in the qube that handles journalists' exports in a lab test. The audit also records five other findings and a related Qubes configuration bug.

2. Journalists using SecureDrop Workstation could lose control of their export qube when someone plugs in an untrusted USB device or compromises `sys-usb`. The full installation test confirmed that keyboard input reached the export qube, but didn't demonstrate root access there. Access to exported files or passphrases wasn't tested.

3. The change adds an advisory, audit notes and two proof pages. It documents the evidence, limitations, precautions and a possible fix. It doesn't change SecureDrop itself.

4. The separate advisory gives affected users the information they need without making them read the entire audit. The proof pages distinguish what the tests demonstrated from what remains unverified. The text doesn't explicitly explain the choice of document structure.

5. I'd ask:
   - Does the advisory's headline accurately reflect the difference between the lab result and the full installation result?
   - Why does the advisory say an enabled service alone establishes that a system is affected when it also describes other necessary conditions?
   - Do the surviving logs support every finding marked confirmed, particularly those whose independent verification logs were lost?
   - Has SecureDrop received the private report requested by its security policy?
   - Do all the proof links resolve, including those pointing to the later audit?

6. I'd have skimmed or skipped these sentences:

   - “That qube is `sd-devices`.” (Both occurrences.)
   - “SecureDrop Workstation is the Freedom of the Press Foundation's project for Qubes OS.”
   - “The rating is this tracker's.”
   - “A verifier checked every finding, partly in its own lab.”
   - “Its results take precedence here.”
   - “The first run missed the existing upstream source-key issue.”
   - “The advisory has the state.”
   - “Our earlier reports to this project, securedrop-workstation#2070 and #2071, are about export paths with spaces in another tool.”
   - “Both commits were the heads of `main` on 14 December 2026.”
   - “No result here depends on timing or memory.”
   - “Names containing `u37` or `U37` retain the audit's internal name.”
   - “The verifier's runs above replace that verdict.”
   - “The logs are unchanged from the runs.”

7. Yes. I'd want to establish exactly which result came from the full installation before accepting the headline claim. There's no collapsed “Testing and verification” section in the supplied text, so I'd open the USB proof page and the linked repeat instead.
