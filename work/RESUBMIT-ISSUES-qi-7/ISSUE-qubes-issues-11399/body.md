### Qubes OS release

R4.3.2 (`qubes-core-qrexec-dom0-4.3.15-1.fc41`)

### Brief summary

A qrexec call from a qube gets no answer if the dom0 process that handles its policy decision is killed by a signal, for example by the OOM killer. The caller is left waiting.

### Steps to reproduce

1. In dom0, add the rule `test.Ask * work personal ask` to a file in `/etc/qubes/policy.d/`.
2. In `work`, run `timeout 60 qrexec-client-vm personal test.Ask; echo exit=$?` and leave the prompt unanswered.
3. In dom0, kill the children of that qube's `qrexec-daemon`, one of which is the handler: `sudo pkill -9 -P "$(pgrep -f 'qrexec-daemon .* work ' | head -1)"`
4. Watch the call in `work`.

My run differed in two points. Its rule named the qubes by a tag. And a GuiVM whose `policy.Ask` service only sleeps kept the call pending, so no prompt was on screen. I didn't test with a real prompt left open, but the daemon should handle the killed child the same way.

### Expected behavior

The call fails with `Request refused`, as it does when the handler exits with an error.

### Actual behavior

The call is still waiting when `timeout` ends it after 60 seconds, and the daemon logs nothing. A later call from the same qube works.

```
work: daemon 798790 children: 799019 799049
killed handler 799019 at 11:03:28
killed handler 799049 at 11:03:28
caller exit=124 after 60 s (124 = still waiting at 60 s)
  daemon log:
  later normal call: arglen=0 from=work 2 exit=0
```

The qube is renamed `work` here. The second child belonged to an earlier call.

### Additional information

The daemon skips a child that didn't exit normally, so it neither refuses the call nor frees its slot: [`reap_children()`](https://github.com/QubesOS/qubes-core-qrexec/blob/205db68abd6d89dff1bc03bce8ce0c88749b7248/daemon/qrexec-daemon.c#L822) in 4.3.15.

This isn't a security issue, since only something in dom0 can kill that process.

Fix: QubesOS/qubes-core-qrexec#256. It also covers #11331.

I tested on bare metal with the stock daemon: [test record](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/8d7f70736332e801560d76c60da0e96a92df698a/proofs/QubesOS__qubes-core-qrexec__256/README.md), [script](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/8d7f70736332e801560d76c60da0e96a92df698a/proofs/QubesOS__qubes-core-qrexec__256/t256.sh), [log](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/8d7f70736332e801560d76c60da0e96a92df698a/proofs/QubesOS__qubes-core-qrexec__256/run.log).

Models used: finding by Gemini 4 Neon, verification by Gemini 4 Neon and Claude Opus 5.5, review by GPT 6.3 Astra, Gemini 4 Neon and Claude Opus 5.5, text by Claude Fable 5.2.

Written with AI assistance.
