# How Qubes OS writes about security

Derived on 14 Dec 2026 from the project's own texts: all 129 Qubes Security Bulletins (QSBs) in qubes-secpack at `808dbca8` (73 from 2020-2026 parsed by section), the QSB template [TPL], 80 "XSAs released" news posts (2020-2026), the XSA tracker page [XSA], the security center page [SEC], 34 review comments on qubes-secpack PRs including QSB drafts, and maintainers' replies on our own security issues. The QSBs are written and signed by the Qubes security team (Marek Marczykowski-Górecki, Simon Gaiser). QSB-127 and QSB-128 credit our account, but their wording is the team's.

## 1. Shape

- Every QSB since 2024 (31 of 31) has the same sections in the same order: a header with number, date and title, then **User action**, **Summary**, **Impact**, **Affected systems**, **Patching**, **Credits**, **References** [TPL]. Optional sections are **Technical details** (code excerpts with file paths and line numbers), **Discussion** (why something is or isn't in scope), **Background** and **Changelog**.
- The title names the flaw the way a user meets it, plus the component. Examples: "Colored frame bypass on certain windows", "Global clipboard injection", "Partial filtering bypass in split-gpg2", "Dom0 arbitrary code execution in qvm-copy-to-vm error reporting". Titles never use function names or severity words. "Potential" marks a flaw not shown to be exploitable ("Potential attacker-controlled format string in qvm-open-in-vm", QSB-119).
- XSA announcements open with one verdict line, "The security of Qubes OS is **not** affected." or "**is affected**". Then comes one line per XSA, giving either the QSB or the reason it doesn't matter for Qubes ([2026-12-11 post](https://www.qubes-os.org/news/2026/12/12/xsas-released-on-2026-12-11/)).
- Length: Summary plus Impact in the QSBs for Qubes' own code since August (118, 119, 120, 124, 127, 128) is 68 to 680 words, median 162. The flaw is explained once in plain words, and the code goes into Technical details.

## 2. Attacker, what they control, and the boundary

The attacker is almost always a qube, named by its role, and the Impact sentence names who gets hurt. In the 2020-2026 Summary and Impact sections, "malicious qube" appears 28 times and "an attacker" 45 times. Across the full 2020-2026 QSB text the rates are 1.98 per 1,000 words for "malicious" and 2.56 for "attacker". Our 20 security-tagged qubes-issues bodies use them at 0.11 and 0.56.

| Slot | How Qubes writes it | QSB |
|---|---|---|
| Attacker | "A malicious qube", "an attacker who has managed to compromise one qube", "a compromised PVH or HVM qube", "a qube running in PV mode", "a malicious stub domain" | 121, 114, 125, 97, 115 |
| Attacker outside a qube | "An attacker who controls an update mirror or who can modify network traffic"; "if an attacker is able to generate input events in an automated way" | 122, 111 |
| What they control | a clause on the attacker noun: "a qube with access to a PCI device"; "A qube that is given permission to call the policy.RegisterArgument service" | 95, 99 |
| Boundary and effect | "inject an arbitrary command into dom0, which allows the attacker to take control of Qubes OS"; "compromise other qubes, including dom0"; "could attempt to attack its net qube" | 118, 125, 129 |
| User action needed | "If an attacker has compromised a qube, and if the user initiates a `qvm-copy-to-vm` call from dom0 to the compromised qube, then ..."; "the user must first press the global clipboard copy shortcut ... while a window belonging to a malicious qube is in focus" | 118, 127 |

## 3. Affected systems: releases and configurations

- Own-code bugs usually get one line: "All supported Qubes OS releases are affected." This is the whole section for QSB-126 to 129.
- Narrow scope gets an "Only" sentence that says whether the default install is affected. For example, "In the default configuration, no qube is allowed to use this service, but users who use the U2F/CTAP proxy may enable sys-usb to use it" (QSB-099). Or "KDE is not installed by default. This means that users must manually install KDE ..." (QSB-105). Or "In the default configuration, this includes all qubes except for sys-net and sys-usb" (QSB-106).
- Components and templates are named: "Only users of split-gpg2 ... are affected" (QSB-124); "Among official Qubes OS templates, only Debian templates are affected" (QSB-119).
- Hardware scope follows the vendor and hedges with "believed" (9 uses): "Only AMD CPUs with the Zen or Zen+ microarchitecture (Family 17h) are believed to be affected" (QSB-112).

## 4. Impact, scaled to severity

The 42,951 words of 2020-2026 QSBs never use "critical", "severe", "serious", "trivially" or a CVSS score. Severity comes from the effect named and the limits stated:

| Level | Wording | QSB |
|---|---|---|
| Whole system | "which allows the attacker to take control of Qubes OS"; "can read and write arbitrary memory belonging to other qubes, including dom0"; "escalate its privileges to those of dom0" | 118, 121, 97 |
| Data of other qubes | "infer data belonging to other qubes"; "can reveal various information about other qubes and the host system" | 114, 106 |
| One qube, but Qubes code meant for untrusted input | "can take control over the qube in which the user invoked qvm-open-in-vm", with a Discussion section explaining the exception | 119 |
| Trust indicators | "A malicious qube can show a window with no normal decorations and with a white border instead of a frame in its own color." | 128 |
| DoS inside a larger issue | "This merely amounts to a denial-of-service attack, but it's included here for completeness." | 127 |

- How sure a claim is shows in fixed phrases. "Can attempt to exploit this vulnerability in order to ..." (9 uses) names a plausible path, not a working exploit. Then "may/might be able to", "believed" (9), "unlikely" (10), "in theory"/"theoretically" (4), and "cannot be ruled out" (18). That last one names a worse outcome than the one described, most often after a crash or DoS statement. Compare "the most probable outcome is a crash" (QSB-129).
- Limits get the same precision as the impact. "This does not affect normal usage, in which ..." (QSB-127). "It does not affect other window decorations" (QSB-104). "does not allow for extracting or manipulating secret keys" (QSB-124). "The leaked memory usually doesn't contain important secrets" (QSB-106). "(which would require discovering and exploiting an independent vulnerability)" (QSB-105). QSB-127 also notes the notification that may alert the user.
- QSBs rarely describe testing. When they report a demonstration, they give its conditions and limits: "He found that it was successfully exploited in less than 3 % of attempts. Moreover, his demonstration required a very long path ..." (QSB-119). Our items always need such a sentence, because the reader can't take our word for it (claim bar).

## 5. What Qubes counts as a security issue, in its own words

| Case | The project's rule | Source |
|---|---|---|
| Denial of service only | "we do *not* classify mere denial-of-service (DoS) attacks as affecting the *security* of Qubes OS". 19 of the 40 reasons in 2026 XSA posts start with "Denial of service only". | [XSA], [XP] |
| Crash from memory corruption | Still a QSB, worded "can crash the hypervisor (and hence the entire system) ... Privilege escalation and information leaks cannot be ruled out." | QSB-115, 088 |
| Inside one qube | "Normally, we do not issue Qubes security bulletins for purely 'in-VM' vulnerabilities". The exception is Qubes' own code meant to process untrusted input. XSA reasons include "In-VM only" and "leaking internal information about a qube only to itself". | QSB-119, [XP] |
| Physical access | "most attacks that require physical access to the system ... fall outside the scope of the Qubes security model". The exception is where "Qubes OS does have control", such as lock-screen input. | QSB-111 |
| Unused or disabled feature, unsupported hardware | "Qubes OS does not use XAPI."; "Shadow paging is disabled in Qubes OS at build time."; "not the target hardware class for Qubes OS" | [XP] |
| Community templates, unsupported features | "community templates are not covered by security support, so there will be no QSB" | [#11350] |
| Defense in depth | A maintainer agreed to the change "as an extra hardening", not as a vulnerability fix | [#11406] |
| Intended behavior | "Is it really? ... I'd say currently it works as intended." | [#11414] |

"Affected" means the *security* of Qubes OS is affected ([XSA]: "**Yes** means that the *security* of Qubes OS *is* affected"). In the QSB-108 draft review, Marek noted that "'affect Xen' is not exactly the same as 'relevant in our use case'" [SP87]. The published QSB-108 says the attacks "are not believed to affect the security of Qubes OS".

## 6. User action and mitigation

- User action comes first. 23 of 31 QSBs since 2024 say: "Continue to update normally [1] in order to receive the security updates described in the 'Patching' section below. No other user action is required in response to this QSB." "No special user action is required" was dropped because "we don't have automatic updates" [SP66].
- Patching lists the package and fixed version per release, and where it goes ("in dom0, and any template used for Interface Qube", QSB-128). It states a restart or Anti Evil Maid reseal explicitly, and mentions a workaround only when one exists.
- Credits: "The issue was reported by <name>." or "See the original Xen Security Advisory."

## 7. Three QSBs as structural models

| | [QSB-118](https://github.com/QubesOS/qubes-secpack/blob/main/QSBs/qsb-118-2026.txt): dom0 code execution in a Qubes tool | [QSB-128](https://github.com/QubesOS/qubes-secpack/blob/main/QSBs/qsb-128-2026.txt): trust-indicator bypass, low impact | [QSB-129](https://github.com/QubesOS/qubes-secpack/blob/main/QSBs/qsb-129-2026.txt): XSA-based, Linux backends |
|---|---|---|---|
| Title | the effect and the tool | the user-visible effect ("Colored frame bypass") | the bug class and the XSA numbers |
| Summary | 1 sentence: "If `qvm-copy-to-vm` is used to copy a file from dom0 to a malicious qube, that qube can inject an arbitrary command into dom0." | 5 sentences: what override-redirect is, why the GUI daemon draws the frame, what went wrong | dated sentence plus the quoted XSA texts |
| Impact | 1 conditional sentence: attacker, user action, dom0, "take control of Qubes OS" | 1 sentence: what the user would see | per direction: frontend to backend (net qube, dom0) and backend to frontend; "most probable outcome is a crash" |
| Extra | Technical details: numbered steps with code excerpts, including why the in-qube variant is not affected | none | note on non-default qube kernels |
| Affected | "All Qubes OS releases are affected." | "All supported Qubes OS releases are affected." | same |

Sources: [TPL] https://github.com/QubesOS/qubes-secpack/blob/main/QSBs/qsb-template.txt · [XSA] https://www.qubes-os.org/security/xsa/ · [SEC] https://doc.qubes-os.org/en/latest/project-security/security.html · [XP] https://www.qubes-os.org/news/2026/12/12/xsas-released-on-2026-12-11/ and the 2020-2026 "XSAs released" posts in https://github.com/QubesOS/qubes-posts · [Q118] https://github.com/QubesOS/qubes-secpack/blob/main/QSBs/qsb-118-2026.txt · [Q128] https://github.com/QubesOS/qubes-secpack/blob/main/QSBs/qsb-128-2026.txt · [Q129] https://github.com/QubesOS/qubes-secpack/blob/main/QSBs/qsb-129-2026.txt · other QSB-N: https://github.com/QubesOS/qubes-secpack/tree/main/QSBs · [SP66] https://github.com/QubesOS/qubes-secpack/pull/66 · [SP87] https://github.com/QubesOS/qubes-secpack/pull/87 · [#N] https://github.com/QubesOS/qubes-issues/issues/N
