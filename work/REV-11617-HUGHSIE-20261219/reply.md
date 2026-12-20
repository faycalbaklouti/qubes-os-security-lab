Agreed on both: dom0 shouldn't need OpenSSL or `jcat-tool verify`, since `qubes-fwupdmgr refresh` already hands the metadata and its .jcat to `fwupdmgr refresh`, which requires the signature. `qubes-fwupdmgr update-heads` is the exception, and the reason for this PR. It never hands its metadata to fwupd: it parses its own download, including custom metadata given with `--url`, and stages the firmware image that metadata names. Handing that download to fwupd first doesn't work, because fwupd rejects the custom feed if `lvfs` already has newer metadata, and otherwise it replaces the stable metadata. Would you rather keep the experimental command and have it read its release from metadata fwupd has already verified, with a separately configured and refreshed remote replacing `--url`, or remove it?

cc @marmarek

Written with AI assistance (code reading, fwupd check and reply by Claude Opus 5.5, plan and reply reviewed by GPT 6.3 Astra).
