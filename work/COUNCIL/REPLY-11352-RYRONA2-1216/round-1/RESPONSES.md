# Responses, council REPLY-11352-RYRONA2-1216 round 1 (reply, QubesOS/qubes-issues)

Author: anthropic/claude-opus-5-5 (writer gate's model; prose_writer.py draft, then this lane). Critic: openai/gpt-6.3-astra (cut pass and reader test). Result: clean, 0 open reader points.

The cut text was taken as the base of the next version, `reply.md` v2. Four places were then changed beyond restoring a removed fact, so v2 goes through round 2.

## Cuts

1. REPLACE "set on purpose by" WITH "set by": accepted. The named directive already answers "not just by chance", and "on purpose" claimed intent nobody stated.
2. Drop "So" before "if `qubes-firewall` fails to start": accepted. The sentence right before it gives the reason.
3. "as shown in [my earlier comment]" to "as [shown earlier]": accepted.
4. "waits until the daemon reports ready, and the daemon only does that after" to "waits for the daemon to report ready, which it does only after": accepted.
5. "A qube whose own rules haven't loaded yet falls through to the default drop." to "Until a qube's rules load, its packets hit the default drop.": accepted.
6. "a SIGKILL or crash after that point" to "a SIGKILL or crash after readiness": changed in v2 to "a SIGKILL or a crash of the running daemon". "After readiness" is a nominalization (W2). Also, a crash before the daemon reports ready is the failed start of paragraph 2, so the phrase has to say "running" in plain words. "SIGKILL" stays as written: plain "killing" would cover `systemctl kill`, which sends SIGTERM by default and so deletes the tables (firewall.py L696, L405).
7. The exception merged into one sentence: changed in v2. The merged sentence had a 12-word subject (style-check S2, "a firewall qube still holding older, less strict rules for the qube's address"). It also called the case an exception to "forwarding is never on while the tables are missing", but the tables exist in that case; what happens is that older rules let blocked packets through. v2 gives the case its own short paragraph: first that blocked packets can get through even when nothing fails, then why, with the PR link.
8. "All of this is from IPv4 tests only, and I didn't test a real system shutdown." to "I tested only IPv4 and didn't test a real system shutdown.": changed in v2. At the end of the text, right after the QubesOS/qubes-core-admin#1042 sentence, it reads as that PR's scope too, but the PR's tests include IPv6 net qubes (its testing fold). The test record also has an IPv6 state check without traffic, so "tested only IPv4" overstates the limit. v2 puts "which sent only IPv4 traffic" into the sentence about the test results and keeps "I didn't test a real system shutdown." as the paragraph's last sentence, before the #1042 paragraph.

## Reader

- Answers 1 and 2 restate the lead correctly, including the failed start and the older rules.
- Answers 3 and 4 ("not stated"): a reply proposes no change. Nothing to fix (the brief asks for no PR promise and no design proposal).
- Answer 5 (does IPv6 behave the same, does a real shutdown confirm the order): rejected for the text. No run sent IPv6 traffic or did a real system shutdown, and this lane runs no new tests. The reply names both limits, so the reader's question is the one the text invites.
- Answer 6 (only the disclosure line skimmed): kept. The disclosure line is required.
- Answer 7 (no Testing and verification section): a reply has no testing fold (D2.6 is for PR bodies). The "my tests" link points to the test record.

## Added in v2, not from the council

- A link to `qubes-network.service` at upstream main for the `Requires=`/`BindsTo=` answer. The brief asks for that answer from code the reply can point to, and paragraph 1 links only `qubes-firewall.service`.
- The disclosure names the tests' models (Claude Opus 5.5 and Gemini 4 Neon, the test record's model line), since the reply reports test results: "Written with AI assistance (code reading and reply by Claude Opus 5.5, tests by Claude Opus 5.5 and Gemini 4 Neon, review by GPT 6.3 Astra)."

style-check --kind reply --repo QubesOS/qubes-issues on v2: 0 failures, 0 warnings (also with --all-linguistics).
