1. The audit checked ten popular Qubes Forum guides against Qubes OS 4.3.2 and found three problems. It explains why none qualifies as a security issue under the Qubes threat model and records what the lab tested, what it missed and what evidence survives.

2. Readers following the Nvidia guide can give an untrusted build qube control of dom0 without realizing it. Readers following the Salt guide can leave sys-backup unrestricted until reboot despite configuring firewall rules. Readers applying the CUDA guide's linked patch can prevent every HVM from starting, including sys-net and sys-usb.

3. The change documents the findings, links the surviving evidence and gives readers steps to check the results. It doesn't fix the guides or change Qubes OS. Nobody has notified the authors.

4. The Nvidia installation requires an explicit trust decision, qubesd behaves as designed, and the CUDA failure affects availability. The report therefore treats all three as guide problems and leaves notification to the user.

5. I'd check whether the surviving scripts and outputs support each finding, especially the claim that every HVM fails to start. With the original logs gone and no independent verification, I'd want a fresh reproduction before relying on that claim. I'd also ask what “until both restart” means in the Salt finding, why the title implies all ten guides change privileged components, and whether `MODELS_REVIEW` will be replaced before merging.

6. I would have skimmed these sentences:

   - “Only the CUDA guide still points to a stubdomain change.”
   - “The tags are estimates.”
   - “Nothing was filed, so no separate priority review ran.”
   - “Those are the VPN and net qube guides, the MAC address and Whonix pointer guides, the audio qube guide, the Kali template, the arkenfox, dark mode and archlinux-minimal guides, and the live mode guide.”
   - “The VirtualBox guide wasn't part of this audit.”
   - “The lab was removed when the audit ended on 13 December.”
   - “The host holding the log copies was rebuilt on 16 December, before this page was written.”
   - “Forum guides have no issue tracker, the forum account belongs to the user, and the agents never post there.”
   - “Only this tracker carries the findings and observations.”

7. There is no “Testing and verification” section to open. I'd open the three proof links because the original logs are gone, and I want to see which results I can independently check against surviving evidence.
