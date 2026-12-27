---
description: Observations - Stefano Stabellini (Xen maintainer, <email>); read before sending anything to a Xen Project list
provenance: "agent suggestion, not a user decision"
---
## Explicit

- [2026-12-15] On 14 Dec 2026 (PST) Stefano replied on xen-devel (msg01088, Message-ID <email>) to our VT-d RFC thread. Xen can't accept our AI-written patches, because every Xen patch needs a Signed-off-by from a real person under the DCO. He offered two ways forward: bug reports without a patch (short description plus reproducer, "very welcome"), or patches signed off by a person. He was friendly and thanked us for the audit. (source: inferred, not a user decision)
- [2026-12-15] We replied to him on xen-devel on 15 Dec. Derived rule (briefs, 15-16 Dec): Xen list mails carry no diff of any form, no Signed-off-by or Tested-by, and link the public proof page.
- [2026-12-21] The user allowed reporting ordinary Xen bugs on xen-devel ("report all normal bugs with proposed patches to xen devel normal", and stub-domain items too). Applied in Stefano's form: patchless xen-devel reports (what breaks, why it isn't a security issue under Xen's AGENTS.md 5.1, a reproducer, the proposed fix described in words, the public proof link), no diff, Signed-off-by or Tested-by; real patches only with a person's real-name Signed-off-by, which the user would have to give. (source: agent suggestion, not a user decision)
- [2026-12-15] The assistant's lane summary cites Stefano Stabellini's xen-devel message of 2026-12-15 as the rule that Xen security bug reports carry no patch, diff or Signed-off-by. The lane therefore turned four Xen kits (vpic, stime2tsc, ioreq, libxl-eject) into patchless reports to security@xenproject.org. (source: agent suggestion, not a user decision)
- [2026-12-22] Stefano Stabellini's December 15, 2026 MSI patch (xen-devel/2026-12/msg01169.html) already covered Xen audit item N4, so the project retired N4 as a duplicate. (source: agent suggestion, not a user decision)
