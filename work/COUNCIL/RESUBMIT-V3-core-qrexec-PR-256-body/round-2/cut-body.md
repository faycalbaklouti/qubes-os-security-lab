If a signal kills the policy handler before it answers, the calling qube waits for a reply until it gives up. `reap_children()` skips the killed child, so its slot stays in use. The daemon now uses exit status 128 + signal, as libqrexec/process_io.c does, and frees the slot. It refuses unanswered calls. If the handler already replied, it logs the exit status instead.

For an unmatched `MSG_SERVICE_CONNECT`, the daemon logs the usually empty ident from the slot after the last one in use. When all 256 slots are full, that slot is past the end of `policy_pending`. The daemon now logs the client's ident, already checked for a trailing NUL.

Both bugs require a dom0 process to kill the handler or connect to the daemon's socket.

<details><summary><strong>Testing and verification</strong></summary>

Each commit passes the unit tests in the Fedora 41 CI image, including ASan/UBSan. Both new tests fail on main and pass with their fixes. I tested three daemons end to end on Qubes OS 4.3.2, each with a throwaway qube: official 4.3.15, v4.3.15 built as a dom0 RPM with both fixes, and that build with both fixes reverted. After the pending `ask` handler was killed, the stock caller hit `timeout 60`; the patched daemon refused the call after 2 s. For an unmatched connection, stock logged an empty ident and the patched daemon logged the client's ident. All three allowed the permitted call, refused the call with no policy and stayed up. The GuiVM's policy.Ask only slept, so no real dialog was tested. Dom0's grant limit capped pending `ask` calls at about 30, below the 256 needed for the read past the array. Full logs, scripts and RPM hashes: https://github.com/faycalbaklouti/qubes-os-security-lab/blob/0f1c6ba98cb2134f443c0f08a667a29e8a5e482c/proofs/QubesOS__qubes-core-qrexec__256/README.md

</details>

<details><summary>Decisive lines</summary>

```
handler killed at ask
  stock:    caller exit=124 after 60 s
  PR:       caller exit=126 after 2 s    out: Request refused
  reverted: caller exit=124 after 60 s

unmatched MSG_SERVICE_CONNECT, ident RV3UNMATCHED
  stock:    Connection with ident  not requested or already handled
  PR:       Connection with ident RV3UNMATCHED not requested or already handled
```

</details>

Fixes QubesOS/qubes-issues#11399
Fixes QubesOS/qubes-issues#11331

Written with AI assistance: AI models found both bugs, wrote the patch, the tests and this text, and ran the tests in a container and on a Qubes OS 4.3.2 machine, with nothing checked by hand.
