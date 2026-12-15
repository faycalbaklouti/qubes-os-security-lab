# Responses, round 4 (shape), QubesOS/qubes-core-admin#997

Author of the code: anthropic/claude-fable-5-2. Critics: openai/gpt-6.3-astra, ai-gateway/gemini/gemini-4-neon
and anthropic/claude-opus-5-5. All three say `ship`, with no blocking point: `RESULT: clean`. Two of the three
are from another model family than the one that wrote the code.

Tree reviewed: 0a3e698ab6af4112d8b9b214e3daf44ae83248a9 (TREE.txt in this folder), commit
e3e4525e63e356080076935cefb91430841bc36e on main a9419362. Nothing was edited after the round, so this is the
tree in the bundle. `git diff --shortstat` against the base: `1 file changed, 4 insertions(+)`, as before the
round. The PR head it replaces has 7 insertions.

## The five answers, as the critics gave them

1. Smallest change: one explicit deny for the service between qubes, placed before later rules can grant
   access. The diff does that, plus a one-line warning and an example in the form the file uses.
2. Owner: `qubes-rpc-policy/90-default.policy`. One place decides (line 26); 0 places on base, 1 on head.
3. Existing parts: the `qubes.ConnectTCP` block at lines 17 to 22 is the idiom, and the patch copies its layout.
   No fixture in the repository tests the default policy lines.
4. To delete: nothing. Opus notes that the example line could go (option D of the plan) and that keeping it
   matches the file.
5. Beyond the bug: nothing. The one intended effect is that a wildcard allow in a file numbered above 90 no
   longer matches between qubes once the service of #703 is installed.

## Non-blocking points

| Critic | Point | Answer |
|---|---|---|
| GPT | The explicit deny also comes before later port-specific `allow` and `ask` rules; earlier exceptions still win | Kept, it is the design of the `qubes.ConnectTCP` rule. FACTS.md states it as the behaviour change: rules for the service belong in a file numbered below 90. |
| Opus | The PR text must say that the rule only matters once #703's service is installed, and must not claim a dom0 deny | In FACTS.md, under "limits". |
| Opus | Before pushing, recheck that #703 still uses the service name and the `+PORT` argument | In push.md, step 1. |
| Neon | None | - |
