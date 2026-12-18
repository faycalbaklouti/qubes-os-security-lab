# RESUBMIT-V3-HEADS-2280-20261218-heads-2280: posted

- time: 2026-12-18T03:26:54Z
- tool: post_apply.py
- verdict: /srv/qubes-lab/runs/completion-20261212/JUDGE-QUEUE/verdicts/RESUBMIT-V3-HEADS-2280-20261218-heads-2280.json
- kind: issue-edit
- target: https://github.com/linuxboot/heads/issues/2280
- result: https://github.com/linuxboot/heads/issues/2280
- title: Untrusted boot media reaches eval/sed and BusyBox cpio traversal in initrd, and Restricted Boot allows unsigned ISOs [sec:high]
- body sha256: f68d11c129627ba24a9cee8c53a1b99f681f7f02477ca1017ac91c9abe7867d2

set the body and title of https://github.com/linuxboot/heads/issues/2280

Already done:
- PATCHed body, title
- logged with log_action.sh

style-check output:

    INFO title: 116 characters before the tag
    INFO words: 743 visible words; human bug reports: median 144, p75 225 (information, never a gate)
    WARN S11 parenthetical: [high] line 3: "Stock and patched `qemu-coreboot-fbwhiptail-tpm2` ROMs built from `..." -> keep one, move the rest out
    INFO S2 heavy_subject: [low] line 3: "Stock and patched `qemu-coreboot-fbwhiptail-tpm2` ROMs built from `..." -> start with a short subject; move the detail after the verb or into its own sentence
    WARN W11 identifier_density: [high] line 3: "Stock and patched `qemu-coreboot-fbwhiptail-tpm2` ROMs built from `..." -> name the behaviour in words; keep one identifier
    WARN W11 identifier_density: [high] line 5: "`kexec-parse-boot.sh:123`, `kexec-parse-bls.sh:53,59,81`, `kexec-bo..." -> name the behaviour in words; keep one identifier
    WARN W11 identifier_density: [high] line 6: "`unpack_initramfs.sh` (called at `kexec-iso-init.sh:296` while prob..." -> name the behaviour in words; keep one identifier
    WARN W11 identifier_density: [high] line 6: "That `cpio` has no `strip_unsafe_prefix()` and extracts over Heads'..." -> name the behaviour in words; keep one identifier
    WARN W11 identifier_density: [high] line 7: "`kexec-iso-init.sh:115-139` doesn't check `CONFIG_RESTRICTED_BOOT=y..." -> name the behaviour in words; keep one identifier
    INFO S3 agentless_passive: [low] line 9: "is also still cached" -> name the actor as subject: `qubesd removes the rule`
    INFO S3 agentless_passive: [low] line 37: "'s gone" -> name the actor as subject: `qubesd removes the rule`
    WARN W11 identifier_density: [high] line 49: "01-heads.patch](https://github.com/faycalbaklouti/qubes-os-security..." -> name the behaviour in words; keep one identifier
    WARN W11 identifier_density: [high] line 50: "`get_header_cpio.c`, adds a `..` guard on the raw headers in `unpac..." -> name the behaviour in words; keep one identifier
    WARN W11 identifier_density: [high] line 52: "Regression checks: parser output and `kexec` arguments for 13 real ..." -> name the behaviour in words; keep one identifier
    INFO S2 heavy_subject: [low] line 52: "parser output and `kexec` arguments for 13 real boot entries (Qubes..." -> start with a short subject; move the detail after the verb or into its own sentence
    WARN S11 parenthetical: [high] line 54: "Not tested: physical SPI-flash boards (ThinkPad, Librem, NovaCustom..." -> keep one, move the rest out
    WARN S6 long_sentence: [high] line 176: "Written with AI assistance: AI models found these bugs, ran the QEM..." -> split after the main clause; one proposition per sentence
    result: 0 failures, 11 warnings
