1. This documents three Qubes OS 4.3.2 audits covering the Admin API, Xen and firewall qubes. It adds an advisory about a restricted GUI domain seeing other qubes' activity, supporting evidence for that finding and an existing disposable-tag issue, and the results of testing Xen without its unused profiler.

2. Users who deliberately restrict their GUI domain to read-only global permissions may still expose the names and activity of qubes it doesn't manage. The default configuration already grants full control. The disposable-tag issue separately allows access beyond the intended scope, although the test did not demonstrate a private volume transfer. The Xen review found no security impact.

3. The change adds five documentation pages. It records the findings, distinguishes confirmed results from rejected claims, describes an untested workaround and links the evidence. It also documents a proposed Xen configuration change. It doesn't change the installed Qubes software.

4. The audit notes explain why some findings stay in the tracker: maintainers requested priority for problems users reported, one finding was already reported, and another was closed as intended behavior. The Xen proposal removes functionality Qubes doesn't use. The GUI workaround blocks the two affected services at the cost of losing legitimate functionality.

5. I'd ask why advisory 89 opens with “Security grounds” but classifies the finding as `bug:low`. The distinction between read-only access and access limited to particular qubes matters here, especially since the documentation doesn't specify what the caller may learn. I'd also check that the workaround's predicted effects are clearly distinguished from observed results, that the linked evidence is available, and that the audit summary doesn't describe the two Xen test runs as identical when their counts differ.

6. I'd have skimmed these sentences on a first pass:

   - “The default Admin API policy groups services into four files by scope and write access ([`generate-admin-policy`][gen]).”
   - “The Xen tree was compared with `stable-4.19` at `43da705865` and `staging` at `fd1959f8f6` (12 December).”
   - “Other dom0 packages: `qubes-core-qrexec-dom0` 4.3.15-1, `qubes-core-admin-client` 4.3.36-1, `salt` 3007.15-2.”
   - “The Admin API audit ran on a private Qubes OS 4.3.2 system in KVM, with KSM on at the host; its verification pass ran on a bare-metal Qubes OS 4.3.2 system with KSM off and on a second private system.”
   - “The Xen review ran its probes on a private system in KVM (KSM on at the host) and on a bare-metal system (KSM off).”
   - “`old-test-1` to `old-test-6` are halted qubes that earlier tests left in the lab image.”
   - “dom0 created the domains with `xl create` and destroyed them after each test.”
   - “Every log ends with `leftover ... domains: 0`.”

7. There's no collapsed “Testing and verification” section in the supplied text. I'd open the linked evidence for the GUI-domain finding and the Xen comparison because those are where the distinction between demonstrated behavior and source-based conclusions matters most.
