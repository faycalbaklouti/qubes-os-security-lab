1. This documents a SecureDrop Workstation audit that found one security issue, five other bugs and a related Qubes configuration problem. The main finding concerns the qube that handles journalists' USB exports. The audit distinguishes what was demonstrated in the lab from what was confirmed on a full installation.

2. Journalists using SecureDrop Workstation could lose control of the qube that handles their exports when an untrusted USB device is attached. The lab demonstrated root access in that qube. Access to exported files or passphrases wasn't demonstrated.

3. It adds an advisory, audit notes and two proof pages. It documents a possible mitigation and its test results. It doesn't change SecureDrop itself.

4. The separate advisory gives affected users a place to check their exposure and understand the limitations. The audit notes explain why the other findings received lower ratings, and the proof pages preserve the evidence behind those decisions.

5. I'd ask whether the advisory's opening claim and “Am I affected?” conclusion are justified by the distinction between the lab and full-install results. I'd also ask whether SecureDrop has received the private report its policy requests. The audit notes say that what root can reach wasn't covered, while the advisory describes some policy checks. I'd want that distinction clarified.

6. I would have skimmed these sentences:

   > That qube is `sd-devices`.

   > Freedom of the Press Foundation develops SecureDrop Workstation for Qubes OS.

   > A verifier checked every finding, partly in its own lab.

   > Its results take precedence here.

   > The first run missed the upstream source-key issue.

   > The side finding cites the `qubes-core-agent-linux` commit above.

   > Both commits were the heads of `main` on 14 December 2026.

   > No result here depends on timing or memory.

   > Names containing `u37` or `U37` retain the audit's internal name.

7. Yes, but there's no collapsed “Testing and verification” section in the supplied text. I'd open the linked proof page and the full-install repeat to understand exactly which conclusions each run supports.
