1. **What is this about?** Qubes initial setup ignores the user's choice to disable automatic USB keyboard acceptance. A compromised sys-usb can consequently send keyboard input to dom0 despite the user explicitly opting out.

2. **What goes wrong today, and for whom?** Users who install Qubes OS 4.3.2 with a USB keyboard attached, enable sys-usb and untick automatic keyboard acceptance still get an allow policy. The kernel option to hide all USB controllers is also missing. The reporter confirmed that dom0 allowed the connection, but didn't test actual keystrokes.

3. **What does the change do?** The linked fix makes initial setup honor the keyboard choice. Existing installations still require manual correction.

4. **Why this approach?** Initial setup already saves the mouse choice but retains the keyboard default. Saving the keyboard choice addresses the cause directly.

5. **What would you check or ask before merging?** I'd check that both checkbox states produce the intended policy and kernel options, that text-mode setup retains its intended defaults, and that users who accept USB keyboards can still type after reboot. I'd also ask why the workaround covers only the policy when the limitation says existing installations need kernel changes too.

6. **Which sentences would you skim or skip?**
   - “It has ignored the keyboard choice since QubesOS/qubes-anaconda-addon#15 introduced it.”
   - “Written with AI assistance: an AI agent ran the install tests and wrote this text, and no person checked them by hand.”

7. **Would you open "Testing and verification"?** Yes, on the linked PR. The issue itself only has a collapsed “Decisive trace (stock install, box unticked)” section. I'd want to see the corrected policy and kernel command line after reboot, along with the regression check for users who keep the box ticked.
