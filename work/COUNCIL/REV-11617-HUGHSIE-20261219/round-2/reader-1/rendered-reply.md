Agreed on both: dom0 shouldn't need OpenSSL or `jcat-tool verify`. `qubes-fwupdmgr refresh` passes the metadata and its .jcat to `fwupdmgr refresh`, which requires the signature. `qubes-fwupdmgr update-heads` is the exception and the reason for this PR: it never hands its metadata to fwupd, but parses its own download, including custom metadata from `--url`, and stages the firmware image that metadata names. Passing that download to fwupd first fails because it rejects the custom feed if `lvfs` already has newer metadata, and otherwise it replaces the stable metadata. Should the experimental command read its release from metadata fwupd has already verified, using a separately configured and refreshed remote instead of `--url`, or should we remove it?

cc @marmarek

Written with AI assistance (code reading, fwupd check and reply by Claude Opus 5.5, plan and reply reviewed by GPT 6.3 Astra).
