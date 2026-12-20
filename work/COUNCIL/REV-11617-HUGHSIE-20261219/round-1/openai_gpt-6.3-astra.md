BLOCKING:
- B assumes a separate remote works with the existing wrapper | `refresh_metadata()` selects only `lvfs` or `lvfs-testing`. The supplied evidence doesn't establish that registering another remote suffices or that `fwupdmgr --json search` returns everything Heads needs. C1.5, T7. | Present B as a design question, not a working replacement. State that it would replace `--url` with a separately configured and refreshed remote.
- “usually the 3mdeb file from `--url`” | W4, T7. The default is the public feed. The documentation and tests establish a custom-feed use case, not its frequency. | “`update-heads` parses its own download, including custom metadata supplied with `--url`.”

NON-BLOCKING:
- “`refresh` needs no check in dom0” (T7) | Say “fwupd already requires a signature on refresh.” This answers [hughsie’s request](https://github.com/fwupd/fwupd/pull/11617#issuecomment-7869597400) without dismissing [marmarek’s defense-in-depth rationale](https://github.com/fwupd/fwupd/issues/8821).
- “handing that file to `fwupdmgr refresh` fails” (W11, S6, T7) | Split the explanation. “fwupd rejects the custom feed if `lvfs` already has newer metadata.” The container tested `fwupdtool` through the shared engine, not the wrapper.
- “Either answer removes … the next revision does it with tests in their own commit” (W11, S6, T6) | Delete the implementation promise. Accept the [OpenSSL objection](https://github.com/fwupd/fwupd/pull/11617#discussion_r4994960056) up front. Keep dependency cleanup and separate test commits in the implementation plan, preserving the VM’s remaining libjcat dependency.
- Addressing the design decision | Ask directly whether to retain the experimental command using verified metadata or remove it. Invite marmarek’s input in that thread given his [earlier position](https://github.com/fwupd/fwupd/issues/8821). Omit release dates, counts and logs. Keep the final disclosure with actual steps and models. PRS.md §5 and D5.1 support one short inline reply, not PR-style folds.

CHOICE: (b), reply without pushing. A trades a smaller diff for rollback failures or replacement of the stable feed. D1 doesn't require a signature; D2 contradicts the review. B preserves the feature at the cost of changing its workflow; C removes it entirely. Neither maintainer authorized that decision. C6.3 favors asking first.

VERDICT: blocks submission
