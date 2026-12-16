# Council RESUBMIT-V3-core-admin-4-PR-1022-body, round 1 (prose, QubesOS/qubes-core-admin), author anthropic/claude-opus-5-5

| critic | state | blocking points | verdict | time |
|---|---|---|---|---|
| cut body.md: openai/gpt-6.3-astra | 8 cuts applied, 0 not found | - | - | 33 s |
| reader body.md: openai/gpt-6.3-astra | ok | 0 | lead restated | 33 s |
| cut title.txt: openai/gpt-6.3-astra | 0 cuts applied, 0 not found | - | - | 31 s |
| reader title.txt: openai/gpt-6.3-astra | ok | 0 | lead restated | 29 s |

RESULT: clean (0 open reader points)

Next step for the author: take each cut text as your text, restoring only a required fact a cut removed (the security grounds, a behaviour change, the one case a reviewer would assume was tested), and delete the sentences the reader quoted in answer 6 unless they hold such a fact; the AI disclosure sentence always stays. Done: the text is clean.

## body.md

Cut text: `/srv/lanes/council/RESUBMIT-V3-core-admin-4-PR-1022-body/round-1/cut-body.md` (8 cuts applied, 0 not found in the text).

### Cuts

- REPLACE "This happens because `admin.Events` forwards the internal `features-request` event and sends the features the qube requested as one field." WITH "`admin.Events` forwards the internal `features-request` event with all requested features in one field."
- REPLACE "That field can be larger than the 64 KiB limit of the event listener in qubesadmin. When it is, the listener exits with `LimitOverrunError`." WITH "If that field exceeds the qubesadmin event listener's 64 KiB limit, the listener exits with `LimitOverrunError`."
- REPLACE "The event is meant for qubesd extensions. This change keeps it out of `admin.Events` by adding it to the filter that already holds `domain-is-fully-usable`. qubesd's own extensions still get it." WITH "The event is for qubesd extensions, which still receive it. The existing `admin.Events` filter now excludes it alongside `domain-is-fully-usable`."
- REPLACE "Clients of `admin.Events` will no longer see any `features-request` event." WITH "`admin.Events` clients will no longer receive `features-request` events."
- REPLACE "The fix commit cherry-picks onto release4.3 without a conflict." WITH "The fix commit cherry-picks cleanly onto release4.3."
- REPLACE "I ran the live test on Qubes OS 4.3.2, first with the stock qubes-core-dom0 4.3.53 and then with the same version rebuilt with this change." WITH "I tested Qubes OS 4.3.2 with stock qubes-core-dom0 4.3.53, then with the same version rebuilt with this change."
- REPLACE "The new unit test fails without the fix and passes with it. It also passes on the branch merged into current main." WITH "The new unit test fails without the fix and passes with it, including after merging the branch into current main."
- REPLACE "CI's commands on main and on each commit gave the same failing tests as main." WITH "CI's commands failed the same tests on main and each commit."

### Reader

1. A qube can stop the daemon that starts GUI daemons for other qubes by sending an oversized features request. The fix keeps the request inside qubesd instead of forwarding it to external event listeners.

2. A single request can make `qvm-start-daemon` exit in dom0. Users then get no GUI daemon for any qube they start afterward. Qubes OS 4.3 is also affected.

3. The existing `admin.Events` filter excludes `features-request`. Extensions inside qubesd still receive it.

4. The event is intended for qubesd extensions. Filtering it avoids exceeding the external listener’s 64 KiB limit, and the author found no consumers in the four client repositories checked.

5. Is `features-request` part of the documented `admin.Events` API? Could third-party clients rely on it? I’d also check that extensions still process ordinary feature requests and that the GUI daemon starts for another qube after the oversized request.

6. I skimmed these sentences:
   - “`admin.Events` clients will no longer receive `features-request` events.”
   - “The fix commit cherry-picks cleanly onto release4.3.”
   - “Written with AI assistance: AI models found the bug in a code audit, wrote the patch and this text, and ran the tests on Qubes OS 4.3.2 and in a container, with no check by hand.”

7. Yes. I’d want to see that the same request stops the daemon before the fix and leaves it running afterward, and that a subsequently started qube actually gets its GUI daemon.

## title.txt

Cut text: `/srv/lanes/council/RESUBMIT-V3-core-admin-4-PR-1022-body/round-1/cut-title.txt` (0 cuts applied, 0 not found in the text).

### Cuts

- none

### Reader

1. This changes which events the admin API sends to subscribers. It excludes `features-request` from the `admin.Events` stream.

2. Not stated.

3. It stops sending `features-request` on `admin.Events`.

4. Not stated.

5. Why should this event stay internal? Do any existing subscribers rely on it? I'd check that feature requests still reach their intended handlers and that subscribers still receive ordinary feature changes.

6. None. I read the whole title.

7. Yes. I'd look for a test showing that the event no longer reaches subscribers while feature processing still works. No testing section is visible here.
