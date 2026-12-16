When a qube closes its playback vchan, `pacat-simple-vchan` in dom0 drains and frees the playback stream. It still reads commands from the record vchan until its connection to the audio server is closed. If a CORK or UNCORK arrives in that window, the daemon passes a NULL stream to libpulse, and libpulse aborts it with a core dump.

The first commit skips the libpulse call while there is no playback stream. It still stores the requested state in `u->play_corked`, the same way it does for a stream that isn't connected yet. This is the same kind of check that c6ce403 added for the record stream.

The second commit fixes a leak. `pa_stream_cork()` returns a `pa_operation`, and the daemon never drops it. Each successful cork therefore leaks one operation, so a qube that keeps sending UNCORK makes the daemon use more and more dom0 memory. A small helper now drops the operation right away, as the `pa_stream_drain()` callers already do, and all six call sites use it. The helper checks for NULL because `pa_stream_cork()` returns NULL for a stream that isn't ready.

The daemon still logs every command in a flood, and this change doesn't address that.

<details><summary><strong>Testing and verification</strong></summary>

I tested on Qubes OS 4.3.2 on real hardware, with dom0 packages built from `main`, then from this branch, then from `main` again, and a test program in a throwaway qube serving the two audio vchans. On `main`, closing the playback vchan and then sending only CORK, or only UNCORK, made the daemon abort with a core dump. With this branch it logged the commands and kept running, and its memory stayed flat over 500,000 UNCORK while it grew on `main`. Playback and microphone recording in a fresh qube worked the same as on `main`, including playback after restarting the qube's audio agent. I didn't test a separate audio qube (sys-audio) or a restart of dom0's audio server. Full logs: PROOF_URL

</details>

<details><summary>Decisive lines</summary>

The qube closes its playback vchan, then sends CORK. On `main`:

```
   pacat-simple-vchan exit status 134
     Assertion 's' failed at ../src/pulse/stream.c:2802, function pa_stream_is_corked(). Aborting.
     Aborted (core dumped)
```

With this branch (exit status 1 comes after the test program serving the vchans has exited):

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
