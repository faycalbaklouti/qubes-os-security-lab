---
description: "Linux sign-off: known identity and personal DCO certification are separate. Kernel AI guidance checked 25 Dec 2026."
provenance: "inferred, not a user decision"
---
Linux commit d4563201f33a022fc0353033d9dfeb1606a88330 (2023-02-26) changed the sign-off example to ask for a known identity, not necessarily a legal name. The commit explicitly accepts nicknames. That does not authorize an agent to certify a DCO or override the project's standing no-pseudonym-signoff instruction. Linux Documentation/process/coding-assistants.rst at a79543c10b20 and upstream on 2026-12-25 reserves certification to humans and says to leave bug-finding/fixing results for reporter review, not send autonomously. Do not conflate Linux and Xen project requirements.

For the Dec 12 xen-netback RFC: two independent source reviews found the cited XCP-ng frontend gets no distinct reconnect signal. The existing proof covers a Linux helper's successful request before the error and data connectivity later, not a Windows RSS or post-error control-channel recovery test. The interrupted Dec 25 test produced no live result. Both throwaway qubes were removed and verified absent.