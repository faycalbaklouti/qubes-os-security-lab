1. **What is this about?** A compromised QEMU stub domain can crash the entire Qubes host by sending Xen a malformed interrupt request. The report demonstrates the crash with a replacement for QEMU, not a compromise of stock QEMU.

2. **What goes wrong today, and for whom?** Every qube on the host goes down. The trigger requires an HVM qube with an attached MSI-capable PCI device and control of its device model, as demonstrated with `sys-net`.

3. **What does the change do?** An experimental Xen rebuild checks the requested vector count even when the request specifies a PIRQ. It rejects the malformed request with `-EDOM` instead of crashing. No upstream fix is proposed here.

4. **Why this approach?** Xen already checks the vector count when allocating a PIRQ, but requests specifying one bypass that check.

5. **What would you check or ask before merging?** This is an issue, not a merge request. I'd ask whether the crash reproduces on the listed 4.19.6-9 package, whether valid multi-MSI requests still work with the check, and who will report the bug upstream.

6. **Which sentences would I skim or skip?**

   - “Upstream Xen allows this request from a device model (`XSM_DM_PRIV`).”
   - “The same restriction remains in xen.git staging 4d908c5ec8 (18 Dec), stable-4.19 f671f965a5, stable-4.20 fd2ecf4e2b and stable-4.22 59e7e39179.”
   - “The Xen contributor guide treats defects that need "the privileges of a device-model or stub domain over its target domain" as ordinary bugs to fix in public (`AGENTS.md` section 5.1 in xen.git staging).”
   - “Written with AI assistance: AI tools found the bug, ran the crash tests and checked the upstream source, and Claude Opus 5.5 wrote this report, which GPT 6.3 Astra reviewed.”

7. **Would I open “Testing and verification”?** Yes, but there's no such fold in the rendered issue. I'd open the linked proof page to check the test setup, the crash trace and the result with the additional check.
