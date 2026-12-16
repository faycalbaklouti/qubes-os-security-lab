1. Qubes OS 4.3.2 ignores the user's choice to disable automatic USB keyboard acceptance during initial setup. The resulting policy still lets sys-usb send keyboard input to dom0.

2. Users who install with a USB keyboard attached, enable sys-usb and explicitly untick the keyboard option get a more permissive policy than they requested. A compromised sys-usb could send input to dom0. The report confirms that dom0 allowed the connection, but actual keystroke delivery wasn't tested.

3. The linked fix makes initial setup honor the keyboard choice. It doesn't correct existing installations.

4. Setup already saves the mouse choice but retains the keyboard default. Saving the keyboard choice at the same point would address the cause.

5. I'd check that the fix produces the expected policy and kernel options with the box unticked, that USB keyboards still work with it ticked, and that text mode retains its intended behavior. I'd also ask whether the policy-only workaround is sufficient, since the report says existing installations need both changes.

6. I'd have skimmed these sentences:
   - “Graphical setup ticks the box when it detects a USB keyboard.”
   - “Text mode has no keyboard option.”
   - “Written with AI assistance: an AI agent ran the install tests and wrote this text, and no person checked them by hand.”

7. There is no “Testing and verification” section in the rendered issue. I'd open “Decisive trace (stock install, box unticked)” to check the connection log, then follow the linked PR for the before/after results.
