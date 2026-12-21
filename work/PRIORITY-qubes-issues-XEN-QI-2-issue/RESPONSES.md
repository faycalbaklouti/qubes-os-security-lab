# Responses to council round 1 (critic openai/gpt-6.3-astra, TAG: [sec:mid])

Blocking 1 (cross-domain corruption and access overclaimed): accepted. The Boundary line now says the qube keeps a writable mapping to a freed page, and that another domain's memory "may be exposed" only if Xen gives the page to it, which wasn't shown. The Kind line says Xen's memory ownership was broken, not "cross-domain memory corruption". The Not low line says "memory Xen can hand to another domain".
Blocking 2 (the P: default sentence about maintainers): accepted and deleted. P: default is the template's default, not a maintainer decision.
Blocking 3 (filing gate): accepted as a finding for the orchestrator. The tag stays [sec:mid], and a last line now says that qubes-maintainer-review allows upstream Xen issues on qubes-issues only when the bug is in a Qubes patch or was shown live on Qubes, which this path isn't.
Non-blocking, stub domains everywhere: reworded to "the default sys-net and sys-usb run with device-model stub domains, as does every HVM qube", kept apart from the QEMU exploit.
Non-blocking, 4.19.6 wording: reworded to "the Xen 4.19.6 build with the Qubes R4.3 configuration has the same path in its disassembly; nothing ran on Qubes".
Non-blocking, AGENTS.md 5.1: reworded to "Xen treats this class as a public bug; Qubes judges its own stub-domain boundary".
Non-blocking, comparison with crash-only reports: deleted. The Not low line now rests on the shown effect and the deployment.
Non-blocking, keep #11325 separate: kept.

# Responses to council round 2 (critic openai/gpt-6.3-astra, TAG: [sec:mid], clean)

Applied all three non-blocking points: "in a configuration every install runs" became "in a common default configuration"; the Not high line now says "The cross-qube read and write in #11325 came from a different path."; the clause "the effect isn't only a crash" was deleted. The filing-gate hold stays in the verdict's last line.
