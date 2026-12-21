# RESPONSES, XEN-QI-8-issue round 1

Author: anthropic/claude-opus-5-5 (this lane session). Critic and reader: openai/gpt-6.3-astra. Round result: clean, 10 cuts applied.

## Cuts

1. First sentence replaced with "An HVM qube's kernel can race Xen's emulated 8259A PIC from two vCPUs and crash the whole host." Accepted, including the shorter "crash the whole host". Follow-up: the replacement puts two possessives in one sentence, one of them on a program (style-check `WARN W12 possessive [high]`, D0 W12). Round 2 has "The kernel of an HVM qube can race its emulated 8259A PIC from two vCPUs and crash the whole host."
2. "The default `sys-net`, `sys-usb` and Windows qubes are two-vCPU HVMs." The shorter form is accepted, but it reads as if Windows qubes were part of the default installation. How common the precondition is in a default install is a required ground (lane brief, D4.1), so round 2 restores that fact: "The default `sys-net` and `sys-usb` are two-vCPU HVM qubes, and so are Windows qubes." FACTS.md: "The default sys-net and sys-usb are 2-vCPU HVM qubes, and so are Windows and other HVM qubes."
3. "Tests ran on upstream Xen under KVM. On Qubes OS, only the source was checked." Accepted. "Under KVM" still says the runs were not on Qubes OS or real hardware.
4. "No security impact demonstrated: Qubes OS doesn't classify denial of service as a security issue." Accepted. The host crash stays in the first sentence.
5. Deleted "For the user, a compromised net qube or USB qube can crash the whole system." Accepted: it repeated the first sentence, which still says in one plain sentence what breaks for the user.
6. "Full commands and logs:" Accepted.
7. "The host keeps running regardless of how a qube's kernel uses its emulated PIC." Accepted.
8. "The Xen security team received and acknowledged the public report without a patch on 16 Dec." Accepted. It matches FACTS.md: "Sent to security@xenproject.org on 16 Dec as a patchless report, public from the start. The security team acknowledged receiving it the same day".
9. "Xen treats host crashes triggered by unprivileged guests as security issues, so an XSA is possible." Accepted. It is the same claim as FACTS.md: "Under Xen's own rules ... a host crash that an unprivileged guest can trigger is a security issue, so a Xen advisory is possible."
10. "Other interrupt sources weren't tested. Whether Qubes HVMs have that serial port is unverified." Accepted.

Also fixed for round 2: cut 5 left a trailing space after "security issue." on line 9.

## Reader

- Answers 1 to 4 restate the lead, the limits and the cause correctly. No change.
- Answer 5 asks whether a default Qubes HVM has the interrupt source the test used, and whether the crash was reproduced on a shipping Qubes Xen build. The text already says both are open (the serial-port sentence, and "On Qubes OS, only the source was checked"). FACTS.md has no answer to either, so nothing is added.
- Answer 6 lists sentences the reader would skim. The upstream-refs sentence and "No advisory or fix is public as of 21 Dec ..." stay: the lane brief requires the upstream status with its refs under Additional information, and the Qubes OS team tracks the bug by them. The disclosure sentence always stays.
- Answer 7, no "Testing and verification" fold: rejected for an issue. qubes-issues takes only the six template headings (D3.2), and the test setup sits in Brief summary and Steps to reproduce, next to the proof link.

## Next

Round 1 is clean. Round 2 runs on the revised text because of follow-ups 1 and 2 (submission council 5b: an edit after a round gets its own review by another family).
