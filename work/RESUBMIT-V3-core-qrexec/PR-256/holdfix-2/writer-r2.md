Title: daemon: free slots for killed policy handlers and log unmatched idents [bug:low]

If a signal kills the policy handler before it answers, the calling qube gets no reply and waits until it gives up. `reap_children()` skips the killed child, so its slot stays in use. The daemon now counts the signal as exit status 128 + signal, as libqrexec/process_io.c does, and frees the slot. It refuses a call that wasn't answered, and if the handler had already answered, it logs the exit status instead.

For an unmatched `MSG_SERVICE_CONNECT`, the daemon logs the usually empty ident from the slot after the last one in use. With all 256 slots in use that slot is one past the end of `policy_pending`. The daemon now logs the client's ident, already checked for a trailing NUL.

Both bugs require a dom0 process to kill the handler or connect to the daemon's socket.

<details><summary><strong>Testing and verification</strong></summary>

Each commit passes the unit tests in the Fedora 41 CI image, including ASan/UBSan. Both new tests fail on main and pass with their fixes. I ran both fixes end to end on Qubes OS 4.3.2, built on v4.3.15 as the dom0 RPM, next to the official 4.3.15 daemon and a build with both fixes reverted, with one throwaway qube under each daemon. After the pending `ask` handler was killed, the stock caller hit `timeout 60`; the patched daemon refused the call after 2 s. For an unmatched MSG_SERVICE_CONNECT, stock logged an empty ident and the patched daemon logged the ident sent. All three allowed the permitted call, refused the call with no policy and stayed up. The GuiVM's policy.Ask only slept, so no real dialog was tested. Dom0's grant limit stopped pending `ask` calls at about 30, short of the 256 needed to reproduce the read past the array. Full logs, scripts and RPM hashes: https://github.com/faycalbaklouti/qubes-os-security-lab/blob/0f1c6ba98cb2134f443c0f08a667a29e8a5e482c/proofs/QubesOS__qubes-core-qrexec__256/README.md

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
