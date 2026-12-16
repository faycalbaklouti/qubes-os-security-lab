# Council RESUBMIT-V3-ISSUES-other-3-reply-128, round 1 (reply, mirage/mirage-net-xen), author claude-fable-5-1

| critic | state | blocking points | verdict | time |
|---|---|---|---|---|
| cut reply.md: openai/gpt-6.3-astra | 9 cuts applied, 0 not found | - | - | 34 s |
| reader reply.md: openai/gpt-6.3-astra | ok | 0 | lead restated | 26 s |

RESULT: clean (0 open reader points)

Next step for the author: take each cut text as your text, restoring only a required fact a cut removed (the security grounds, a behaviour change, the one case a reviewer would assume was tested), and delete the sentences the reader quoted in answer 6 unless they hold such a fact; the AI disclosure sentence always stays. Done: the text is clean.

## reply.md

Cut text: `/srv/lanes/council/RESUBMIT-V3-ISSUES-other-3-reply-128/round-1/cut-reply.md` (9 cuts applied, 0 not found in the text).

### Cuts

- REPLACE "Yes, with one update to point 1 since your #47 landed." WITH "Yes. Your #47 changed only point 1."
- REPLACE "The only peer value that still does is a TX response status the code doesn't know:" WITH "Only an unknown TX response status still ends `listen`:"
- REPLACE "from inside `Lwt_ring.Front.poll` in `listen`" WITH "from `Lwt_ring.Front.poll` in `listen`"
- REPLACE "Point 2: right. On the failed grant copy the backend writes an ERROR response for that fragment and then fails, so the `Lwt_list.iter_s` in `assemble_packet` stops there and the second fragment never gets a response." WITH "Point 2: when the grant copy fails, the backend replies ERROR for that fragment, then fails. This stops `Lwt_list.iter_s` in `assemble_packet`, leaving the second fragment unanswered."
- DELETE "Still happens with #47."
- DELETE " (the same line 114)"
- REPLACE "DROPPED is matched explicitly: `check_reply` calls failwith on DROPPED, NULL and ERROR" WITH "`check_reply` explicitly matches DROPPED, NULL and ERROR and calls failwith"
- REPLACE "which is what puts it into `Lwt.async_exception_hook`" WITH "which sends it to `Lwt.async_exception_hook`"
- REPLACE "When yours is up, we can run these reproducers against it as we did on mirage/shared-memory-ring#47." WITH "We can run these reproducers against your PR as we did for mirage/shared-memory-ring#47."

### Reader

1. This is a follow-up on three reported failure cases after testing shared-memory-ring#47. That change fixes two ways to stop the listener, but other failures remain. The authors offer to test a maintainer’s fix.

2. An unknown TX response status still stops the Mirage frontend’s listener. A failed grant copy leaves the backend’s second fragment unanswered. Even recognized non-success TX statuses can send an exception to the frontend’s asynchronous exception hook. The effect on applications is not stated.

3. With #47, an oversized RX batch and `req_prod = 9999` no longer stop `listen`. The authors aren’t proposing a further patch.

4. Not stated.

5. I’d ask what the exception hook does in a running unikernel, whether the unanswered fragment prevents further progress, and which cases were reproduced with a real frontend and backend. I’d also need the actual proof link in place of `PROOF_URL`.

6. “Yes.”  
   “Point 3: neither.”  
   “Written with AI assistance (code reading and harness re-run, Claude Opus 5.5; text, Claude Fable 5.1; review, the council critic).”

7. There’s no “Testing and verification” section. I’d open the run log to see which failures persisted with #47 and what the harness observed.
