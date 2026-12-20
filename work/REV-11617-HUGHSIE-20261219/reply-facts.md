# Facts for the reply (fwupd/fwupd#11617, inline review thread)

Where it goes: a reply in hughsie's inline review thread on `contrib/qubes/src/fwupd_receive_updates.py` line 116, the `openssl cms -verify` call this PR adds. One reply answers two comments by hughsie, the fwupd maintainer:

- 19 Dec, PR comment: "I am getting a bit frustrated by the amount of code the qubes support requires. Now that jcat is handled inside fwupd, we shouldn't really be requiring to use `jcat-tool verify`"
- 20 Dec, inline comment on the openssl line, with "changes requested": "yet another external tool seems kinda crazy"

Reader: hughsie. He wrote fwupd's jcat code and its rollback check; don't explain fwupd to him. marmarek (Qubes maintainer) marked `update-heads` experimental and wrote most of its later commits.

What the reply says, in this order:

1. Agree with both comments up front: dom0 shouldn't run OpenSSL or `jcat-tool verify`, because fwupd already requires a signature on refresh (`qubes-fwupdmgr refresh` hands the metadata and its .jcat to `fwupdmgr refresh`).
2. `qubes-fwupdmgr update-heads` is the exception, and the reason for this PR. It never hands its metadata to fwupd: it parses its own download, including custom metadata given with `--url`, and stages the firmware image that metadata names.
3. Handing that download to fwupd first doesn't work: fwupd rejects the custom feed if `lvfs` already has newer metadata, and otherwise it replaces the stable metadata.
4. The one question, asked directly: keep the experimental command and have it read its release from metadata fwupd has already verified (a separately configured and refreshed remote would replace `--url`), or remove it?
5. A cc to @marmarek, since the command is his.

Leave out: line counts, dates, fwupd output, links, folds, a promise about the next revision, any offer, apology or thanks.

Form: plain prose, no list, no headings, three to five short sentences plus the cc and the disclosure. The question is a direct question.

Last line, exactly: `Written with AI assistance (code reading, fwupd check and reply by Claude Opus 5.5, plan and reply reviewed by GPT 6.3 Astra).`
