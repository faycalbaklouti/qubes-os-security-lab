# Responses to council round 3 (patch), QubesOS/qubes-core-admin#1032

Round 3 reviewed commit 823b5d69 (tree a9842ffc). RESULT: clean, no blocking point. Written 14 Dec 2026 by the code author, Claude Fable 5.2 (session 4). The tree is unchanged. Three sentences of the commit message are written again after this round, so the shape round reads the final message: commit db5f38c6, tree a9842ffc.

`git diff --shortstat` against `main`: 18 insertions, 1 deletion before and after this round.

## openai/gpt-6.3-astra

- Keep the prefix, the handler and the one-tag test: kept.
- Sentence 1 makes the reader wait for the permission that matters: rewritten, see the next critic's first point, which goes further.
- "From any other qube, qubesd now refuses the call ...": rewritten, "qubesd now refuses these tag changes from any other qube, even where policy allows them."
- The last sentence leaves out the partial result: partly taken. It now names the error the user sees ("Request refused"). That the qube exists afterwards, without the tag and without its data, is in FACTS.md for the PR text.
- Keep the bare issue reference, one commit, no trailer: kept.
- Keep the #1010 merge constraint in the PR text: it is in FACTS.md.

## anthropic/claude-opus-5-5

- "may set tags" hides who the attacker is; an unmodified disposable copies the tags stored in the backup: accepted. This is the reason for the change, and my sentence lost it. Now: "The disposable of a paranoid backup restore sets the tags listed in the untrusted backup on the qubes it restores. So a backup can give a restored qube backup-restore-mgmt."
- "the call" has no antecedent: fixed, as above.
- "The client", "yet" and "fails": accepted. Now: "qvm-backup-restore doesn't skip these tags, so a paranoid restore of a backup that carries one stops with "Request refused" at that tag." I name the tool the message already names instead of the package.
- Send the one-line client skip as its own qubes-core-admin-client PR and link it as a companion: out of this lane's scope, recorded as its own item. The client repository is not in this lane's list, and the change needs its own live run against qubesd with this commit. It is in `TRACKER-NOTE-client-restore-backup-restore-tags.md`, in the lane's SUMMARY.md for the orchestrator and in the queue item's notes, with the critic's advice not to fold it into client#543.
- The #1010 constraint and the release4.3 statement belong in the PR text: both are in FACTS.md.
- The test is fine as it is: kept.

## ai-gateway/gemini/gemini-4-neon

- "the call", the fronted phrase and "local policy": fixed. "local" is gone, because the case of paragraph 1 is allowed by the shipped restore policy.
- "The client" shifts the term: fixed, the sentence names `qvm-backup-restore` like the one before it.
- Use the project's full phrase on first mention: accepted, "paranoid backup restore".

## Commit message now

```
Let only dom0 change backup-restore-* tags

The disposable of a paranoid backup restore sets the tags listed in
the untrusted backup on the qubes it restores. So a backup can give a
restored qube backup-restore-mgmt. The tag stays after the restore
and gives that qube the rights of 85-admin-backup-restore.policy: it
can list all qubes and create new ones.

Add backup-restore- to the protected tag prefixes. qvm-backup-restore
in dom0 still sets and removes these tags, and qubesd still adds
backup-restore-in-progress itself. qubesd now refuses these tag
changes from any other qube, even where policy allows them.
qvm-backup-restore doesn't skip these tags, so a paranoid restore of
a backup that carries one stops with "Request refused" at that tag.

QubesOS/qubes-issues#11358
```

`style-check --kind commit-msg --repo QubesOS/qubes-core-admin`: 0 failures, 0 warnings. `style-check --kind shape`: 0 failures, 0 warnings, tree a9842ffcd18a276c3b8606cc6e85fb6a8835e157.
