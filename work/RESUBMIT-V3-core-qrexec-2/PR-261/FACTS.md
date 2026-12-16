# Facts for QubesOS/qubes-core-qrexec#261 (held; no body written)

Status: the revision on tree `e1083e869bb4e20f1a186cb90fed145bd09440e7` is held. Its shape round hasn't run (the council's three rounds are used; a fourth needs GRANT-ROUND-4 from the orchestrator), and the live run of 16 December found the mixed-version problem below, which needs a maintainer's decision. The description skill writes a body only after the shape round says ship, so there is no body.md.

Title if sent: `Read and write long qrexec requests in parts [bug:low]` (the fix commit's subject plus the tag; the posted title is `daemon, agent: chunk control-vchan payloads over 4 KiB [bug:low]`).
Kind: `bug:low` (as posted). No security claim: the effect is loss of qrexec for a qube, a denial of service.
Issue: `Fixes QubesOS/qubes-issues#11377`.
Proof page: proof-for-publish/QubesOS__qubes-core-qrexec__261-v3/README.md.

## Symptom, who, when (official 4.3.15 packages, 16 December run)

- A qube that calls another with a 4,500-byte service argument gets "Request refused", and its own dom0 daemon exits ("Error while vchan recv params4(service_name), exiting"). The qube has no qrexec until it restarts.
- dom0 sending a 5013-byte command line with `qrexec-client -d` makes the target's daemon exit ("Error while vchan send buf, exiting").
- The posted body said long dom0 command lines already worked with the official packages. That came from a 12 December run with `qvm-run`, which sends the command to `qubes.VMShell` on standard input, so the command line itself stayed short.

## Cause

- Control messages longer than the 4096-byte vchan ring need several reads or writes. The daemon reads the trigger parameters with one `libvchan_recv()` and sends the command line with one `libvchan_send()`; the agent reads the command line with one `libvchan_recv()`. The agent already sends a long trigger request in parts.

## The change

- `read_vchan_all()` and `write_vchan_all()` for the trigger parameters (v3 and v4), the command line in both forms (explicit user and `DEFAULT:`), and the agent's read of the command line. Headers and fixed-size parts stay single calls. Diff against `main`: +60 -7 (posted head +75 -16).

## Verification (16 December, bare-metal Qubes OS 4.3.2, KSM off)

- With the change in dom0 and in the qubes: the 4,500-byte call is delivered (`arglen=4500`), both daemons keep running; the 5013-byte command line works for an explicit user and for `DEFAULT` (`wc -c` prints 5001); short calls keep working afterwards.
- Unit: fix only 404, both commits 409, ASan/UBSan 409, fuzz and vim pass, lint clean; each of the five new tests blocks on `main` plus the tests (stopped after 60 s) and passes with the fix in about 0.3 s.

## The open problem: new daemon, old agent

- dom0 with the change, target qube with the official 4.3.15 agent: the 4,500-byte call from a qube with the change times out after 60 s, and the target's daemon exits ("Error while vchan send buf, exiting"); the target has no qrexec until it restarts.
- With the official dom0, the caller's own daemon exits before anything is forwarded, and a request short enough for it gives a command line that is shorter still (source name at most 31 characters against the 64-character target field), so one qube can't make another lose qrexec. With the change and an old agent in the target, it can.
- This happens while dom0 has the update and a template doesn't yet, and in qubes whose templates update later. The repository guide records the maintainers' rule that an old agent with a new daemon must keep working during an update (#182, #141) and that a working behaviour stays (#98, #204).
- Options for the maintainers, none chosen here: (A) accept it, since the call already failed before and only the qube that loses qrexec changes; (B) read the trigger in parts but refuse a command line longer than the ring instead of forwarding it, so nobody loses qrexec but long calls stay impossible; (C) have the agent announce in its hello that it reads long messages in parts, and forward long command lines only to such agents (a protocol change that needs negotiation).

## Other limits

- Two long messages crossing in both directions at the same moment: both sides wait for each other (TRACKER-NOTES.md 1).
- The tests block instead of failing on unfixed code, because the vchan library retries its wait after SIGTERM (TRACKER-NOTES.md 4).
