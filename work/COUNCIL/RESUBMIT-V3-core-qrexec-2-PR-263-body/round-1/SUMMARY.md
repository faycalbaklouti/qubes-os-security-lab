# Council RESUBMIT-V3-core-qrexec-2-PR-263-body, round 1 (prose, QubesOS/qubes-core-qrexec), author anthropic/claude-fable-5-1

| critic | state | blocking points | verdict | time |
|---|---|---|---|---|
| cut body-r1.md: openai/gpt-6.3-astra | 10 cuts applied, 1 not found | - | - | 39 s |
| reader body-r1.md: openai/gpt-6.3-astra | ok | 0 | lead restated | 37 s |

RESULT: clean (0 open reader points)

Next step for the author: take each cut text as your text, restoring only a required fact a cut removed (the security grounds, a behaviour change, the one case a reviewer would assume was tested), and delete the sentences the reader quoted in answer 6 unless they hold such a fact; the AI disclosure sentence always stays. Done: the text is clean.

## body-r1.md

Cut text: `/srv/lanes/council/RESUBMIT-V3-core-qrexec-2-PR-263-body/round-1/cut-body-r1.md` (10 cuts applied, 1 not found in the text).

### Cuts

- REPLACE "A compromised qube can choose which RemoteVM its call reaches, when two or more RemoteVMs sit behind the same relay qube." WITH "A compromised qube can choose which RemoteVM its call reaches when two or more share a relay qube."
- REPLACE "dom0 decides the target, by the user's choice in the prompt of an `ask` rule or by `target=` of an `allow` rule, but the call reached the RemoteVM the caller named." WITH "The caller's choice overrode the user's selection in the dom0 `ask` prompt or the target set by `allow target=`."
- REPLACE "I showed it with the stock `ask` rule for file copies: the file landed in the RemoteVM the caller named, while dom0 logged the one the user picked." WITH "With the stock `ask` rule for file copies, the file reached the RemoteVM the caller named while dom0 logged the one the user picked."
- REPLACE "An explicit `deny` for the RemoteVM the caller names still denies, and the other system's policy still applies." WITH "An explicit `deny` for the caller's target still blocks the call. The other system's policy still applies."
- REPLACE "dom0 names the RemoteVM in the transport service it asks the relay to run, `TRANSPORT_RPC+<target>+<service>`. `AllowResolution.execute()` took `<target>` from the request. It now takes the name of the resolved target." WITH "`AllowResolution.execute()` now uses the resolved target's name instead of the caller's target in `TRANSPORT_RPC+<target>+<service>`."
- REPLACE "The name rather than the resolved target as given, because a request or a policy can give it as `uuid:...` and the relay looks RemoteVMs up by name." WITH "A request or policy can specify a UUID, but the relay looks up RemoteVMs by name."
- REPLACE "One behaviour change beyond the issue: a call that gives a RemoteVM by UUID used to be refused by the relay and now runs." WITH "The relay now accepts calls that name a RemoteVM by UUID instead of refusing them."
- DELETE "The second commit adds two tests to `TC_40_evaluate`, one for each case."
- REPLACE "with one system playing both the calling and the remote side." WITH "with one system on both sides."
- REPLACE "and on `main` the unit tests and lint pass on each commit, with the two new tests failing without the fix." WITH "and unit tests and lint pass on each `main` commit. Both new tests fail without the fix."

### Reader

1. A compromised qube can redirect a call to a different RemoteVM than the one the user or policy selected, provided both share a relay. The same target handling bug also breaks ordinary file copies to RemoteVMs selected in the prompt.

2. Users with multiple RemoteVMs sharing a relay can send a file to the wrong destination while dom0 logs the intended one. Users who run `qvm-copy <file>` and select a RemoteVM get “Request refused”. Default installations have no RemoteVMs.

3. `AllowResolution.execute()` puts the resolved target's name in the transport RPC argument instead of the caller's requested target. This also allows requests that identify a RemoteVM by UUID.

4. Policy resolution already determines the destination. The relay needs that destination's name because it looks up RemoteVMs by name, not UUID.

5. I'd check that `ask` and `allow target=` both deliver to the resolved destination and that the dom0 log agrees with the actual recipient. I'd also check UUID resolution, `@default`, explicit denials, and whether the relay itself needs any changes. The last sentence leaves that unclear.

6. I would have skimmed these sentences:
   - “The same happened with `allow target=`, by name and by UUID.”
   - “Written with AI assistance: AI models found the redirect case, wrote the patch, the tests and this text, and ran all tests, with nothing checked by hand.”

7. Yes. I'd want to see evidence from both receiving RemoteVMs, since the dom0 log alone can't establish where the file went. I'd also check that the original file copy failure is covered.
