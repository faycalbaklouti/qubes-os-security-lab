INFO title: no --title given; title checks skipped
WARN lead: the first sentence names code: 'These 18 patches fix the Xen `4.19.6-6` / `4.19.6-7` hypervisor, the C'
INFO words: 1025 visible words; human bug reports: median 144, p75 225 (information, never a gate)
WARN W11 identifier_density: [high] line 3: "These 18 patches fix the Xen `4.19.6-6` / `4.19.6-7` hypervisor, th..." -> name the behaviour in words; keep one identifier
WARN W11 identifier_density: [high] line 3: "The most important is `11325`: after `XENMEM_decrease_reservation`,..." -> name the behaviour in words; keep one identifier
INFO W8 vague_quantifier: [low] line 3: "several" -> give the number if it is known
WARN W11 identifier_density: [high] line 5: "All patches target the Qubes OS 4.3.2 `release4.3` trusted computin..." -> name the behaviour in words; keep one identifier
WARN S11 parenthetical: [high] line 53: "This audit closed both bundled issues: [qubes-issues#11326](https:/..." -> keep one, move the rest out
WARN W11 identifier_density: [high] line 53: "`11326e` also applies cleanly on `qubes-gui-daemon` `v4.3.20` ([`....." -> name the behaviour in words; keep one identifier
WARN W11 identifier_density: [high] line 55: "Deploy `11327-xen-419-xenstored-domain-uaf.patch` with its **mandat..." -> name the behaviour in words; keep one identifier
WARN W11 identifier_density: [high] line 59: "All 18 patches built cleanly into production binaries without suppr..." -> name the behaviour in words; keep one identifier
INFO S2 heavy_subject: [low] line 59: "Each deterministic ASan, UBSan and LSan test linked against the rea..." -> start with a short subject; move the detail after the verb or into its own sentence
WARN S6 dash_semicolon: [high] line 59: ";" -> end the sentence at the semicolon
WARN W11 identifier_density: [high] line 88: "On `qubes-vmm-xen` `v4.19.6-7` (`9a0e6ec`, published in R4.3 `curre..." -> name the behaviour in words; keep one identifier
WARN W11 identifier_density: [high] line 88: "Apply the other 11 Xen and `xenstored` patches here and the 3 `xen-..." -> name the behaviour in words; keep one identifier
WARN W11 identifier_density: [high] line 88: "Then apply [`../saturation/s1-xen-boot/`](../saturation/s1-xen-boot..." -> name the behaviour in words; keep one identifier
WARN W11 identifier_density: [high] line 88: "Finally apply [`../post-saturation/p1-xen-419/`](../post-saturation..." -> name the behaviour in words; keep one identifier
WARN S11 parenthetical: [high] line 90: "For the QEMU `9.0.2` stubdomain, stack the 4 `11326a..d` patches an..." -> keep one, move the rest out
WARN S6 long_sentence: [high] line 90: "For the QEMU `9.0.2` stubdomain, stack the 4 `11326a..d` patches an..." -> split after the main clause; one proposition per sentence
WARN W11 identifier_density: [high] line 90: "For the QEMU `9.0.2` stubdomain, stack the 4 `11326a..d` patches an..." -> name the behaviour in words; keep one identifier
WARN S6 dash_semicolon: [high] line 90: ";" -> end the sentence at the semicolon
result: 0 failures, 17 warnings
