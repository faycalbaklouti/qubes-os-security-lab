A qube can make its audio daemon in dom0, `pacat-simple-vchan`, abort with a core dump. It does this by sending CORK or UNCORK after closing its playback vchan. A qube that keeps sending UNCORK can also make the daemon grow without limit. I found no isolation break: the qube only crashes or bloats its own daemon.

The first commit fixes the abort. When the playback vchan closes, the daemon drains the playback stream and frees it. It still reads commands from the record vchan until its connection to the audio server closes. A CORK or UNCORK in that window passes a NULL stream to libpulse, and libpulse aborts. The daemon now skips the libpulse call when there is no playback stream. It still stores the requested state in `u->play_corked`, as it does for a stream that isn't connected yet. This is the same kind of check that c6ce403 added for the record stream.

The second commit fixes the leak. The daemon never drops the `pa_operation` that `pa_stream_cork()` returns, so each call leaks one. A small helper now drops it right away, as the `pa_stream_drain()` callers already do. The helper checks for NULL because `pa_stream_cork()` returns NULL for a stream that isn't ready.

The daemon still logs every command in a flood, and this PR doesn't change that. I dropped the earlier version's per-read coalescing of commands.

<details><summary><strong>Testing and verification</strong></summary>

I tested on Qubes OS 4.3.2 on real hardware, using dom0 packages built from `main` and from this branch. A test program in a throwaway qube served the two audio vchans in place of the qube's agent. On `main`, CORK or UNCORK after closing the playback vchan aborted the daemon with a core dump. With this branch, the daemon logged the command and kept going. Five rounds of 100,000 UNCORK grew the daemon's RSS from 11,180 kB to 60,860 kB on `main`, and it stayed at 14,840 kB with this branch. In a fresh qube with its own PipeWire agent, playback, microphone recording and playback after restarting the agent all worked as on `main`. I didn't test a separate sys-audio qube or a restart of dom0's audio server. Full logs are on the proof page: PROOF_URL.

</details>

<details><summary>Decisive lines</summary>

The qube closes its playback vchan and then sends CORK. On `main`:
```
   pacat-simple-vchan exit status 134
     Assertion 's' failed at ../src/pulse/stream.c:2802, function pa_stream_is_corked(). Aborting.
     Aborted (core dumped)
```
This branch (the exit status is 1 because the test program serving the vchans had already exited):
```
   pacat-simple-vchan exit status 1
     1797342955.119841 Stream already corked
     1797342955.122492 vchan_is_eof
   core dumps since the case started: 0
```
RSS 3.5 s after each round of 100,000 UNCORK:
```
main:        before 11180 kB, round 5 60860 kB
this branch: before 14840 kB, round 5 14840 kB
main again:  before 14724 kB, round 5 64812 kB
```

</details>
