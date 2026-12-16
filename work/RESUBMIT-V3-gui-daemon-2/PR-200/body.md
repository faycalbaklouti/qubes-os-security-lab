When a qube closes its playback vchan, `pacat-simple-vchan` in dom0 drains and frees the playback stream. It reads commands from the record vchan until the audio server connection closes. A CORK or UNCORK in that window makes the daemon pass a NULL stream to libpulse, which aborts the daemon with a core dump.

Without a playback stream, the daemon skips the libpulse call and saves the requested state in `u->play_corked`, as it does before the stream connects.

The daemon leaks the `pa_operation` returned by each successful `pa_stream_cork()` call. A qube can keep increasing dom0 memory use by sending UNCORK repeatedly. All six callers now use a helper that drops the operation immediately, as `pa_stream_drain()` callers do. The helper checks for NULL, which `pa_stream_cork()` returns when the stream isn't ready.

The daemon still logs every command in a flood.

<details><summary><strong>Testing and verification</strong></summary>

I tested on Qubes OS 4.3.2 on real hardware, with dom0 packages built from `main`, then from this branch, then from `main` again, and a test program in a throwaway qube serving the two audio vchans. On `main`, closing the playback vchan and then sending only CORK, or only UNCORK, made the daemon abort with a core dump. With this branch it logged the commands and kept running, and its memory stayed flat over 500,000 UNCORK while it grew on `main`. Playback and microphone recording in a fresh qube worked the same as on `main`, including playback after restarting the qube's audio agent. I didn't test a separate audio qube (sys-audio) or a restart of dom0's audio server. Full logs: https://github.com/faycalbaklouti/qubes-os-security-lab/blob/238befc8d91f79741fbe705bbc307f693b392936/proofs/QubesOS__qubes-gui-daemon__200-revision/README.md

</details>

<details><summary>Decisive lines</summary>

The qube closes its playback vchan, then sends CORK. On `main`:

```
   pacat-simple-vchan exit status 134
     Assertion 's' failed at ../src/pulse/stream.c:2802, function pa_stream_is_corked(). Aborting.
     Aborted (core dumped)
```

With this branch (status 1 follows the vchan test program's exit):

```
   pacat-simple-vchan exit status 1
     1797342955.119841 Stream already corked
     1797342955.122492 vchan_is_eof
   core dumps since the case started: 0
```

Daemon RSS, before the first and after the fifth round of 100,000 UNCORK:

```
main:        before 11180 kB, round 5 60860 kB
this branch: before 14840 kB, round 5 14840 kB
main again:  before 14724 kB, round 5 64812 kB
```

</details>

Written with AI assistance: AI agents found the bug, wrote the patch and this text, and ran the tests on Qubes OS 4.3.2 on real hardware, with nothing checked by hand.
