# Fact sheet: reply in marmarek's review thread on QubesOS/qubes-core-qrexec#263

The PR fixes QubesOS/qubes-issues#10914. For a call that ends at a RemoteVM, dom0 tells the relay qube which RemoteVM to reach, inside the service name `TRANSPORT_RPC+<target>+<service>`. The PR changed that line in `AllowResolution.execute()` (RemoteVM branch of `qrexec/policy/parser.py`) from the caller's `request.target` to the name of the resolved target:

    service = f"{transport_rpc}+{target_info['name']}+{request.service}"

`target_info` is the system-info entry of the resolved target. The other branches of the same function write `target={self.target}` for qrexec-daemon.

What marmarek wrote (20 Dec, an inline comment on that line, in a review with "changes requested" and no other text): "`self.target` as in the non-remote case?"

Facts for the reply (all checked in this lane):
- The two branches hand the target to different readers. qrexec-daemon takes a name or a `uuid:...` in `target=`. The relay can find a RemoteVM only by its name: qubes-core-admin writes only `/remote/<name>` into the relay's QubesDB, at https://github.com/QubesOS/qubes-core-admin/blob/fb2b66d8a11b8d11ded97decce978ce9b18c6f28/qubes/ext/relay.py#L38-L42 (this is the one link in the reply; put it on the words about the relay's lookup by name).
- `self.target` is the resolved target, and it stays a `uuid:...` string after an `allow target=uuid:...` rule (the repository's own `test_087_eval_override_target_uuid` checks this).
- So with `self.target`, such a rule would give the relay the UUID even when the calling qube named that same RemoteVM, and the relay would refuse the call. On `main` that call works, because `main` passes the name the caller gave.
- The UUID redirect test in this PR fails with `self.target` (the relay gets `uuid:3d225b39-...` instead of `test-remotevm1`). Mention it only as "the UUID redirect test in this PR" and only if the reply still fits in two sentences; never give its full name.
- Decision: the line stays as it is, nothing is pushed. Say so in a few words (for example "so I kept the name").

Must not: argue, quote or repeat his comment, explain Qubes basics, offer alternatives ("I can ..."), ask a question, thank, use headings or lists, add a second link, or use more than two code identifiers in a sentence.

Length: one or two short sentences, plain prose, then the disclosure line.

Last line, exactly in this form: Written with AI assistance (test runs by Claude Opus 5.5, reply drafted by WRITER_MODEL, checked by CRITIC_MODEL).
Leave the tokens WRITER_MODEL and CRITIC_MODEL as they are; they are filled in afterwards.
