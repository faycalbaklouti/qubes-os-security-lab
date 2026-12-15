### Qubes OS release

Qubes OS 4.3.2 (`qubes-audio-daemon` 4.3.20-1)

### Brief summary

A compromised qube can get audio that dom0 records after the user detaches its microphone. It reads its recording stream slowly or not at all, and dom0 keeps recording for as long as it does. No qube has the microphone by default, so this needs a qube that the user attached it to. I tested this with audio in dom0 and a test program in place of the audio agent in the qube. In six runs dom0 kept the capture stream open until the program read fast again, 7.6 to 8.0 s after the detach. In one of the three runs with a slow reader, the qube received 881,852 bytes recorded after the detach.

### Steps to reproduce

The test script [`t198d.sh`](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/7f99c9eb6469e9253d7a97e394a8cd45b6699d3c/proofs/QubesOS__qubes-gui-daemon__198/t198d.sh) runs these steps. It uses helper functions that the test record doesn't include, so the steps give its commands.

1. Create a qube whose audio qube is dom0, and start it. Build the [test program](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/7f99c9eb6469e9253d7a97e394a8cd45b6699d3c/proofs/QubesOS__qubes-gui-daemon__198/l2pa_guest.c) against `libvchan` and copy it to `/tmp` in the qube.
2. In the qube, stop the audio agent and run the test program in its place. It reads the recording stream at 64 bytes per 100 ms for 14 s, then as fast as it can:

   ```sh
   systemctl --user mask --runtime --now pipewire.socket pipewire-pulse.socket pipewire.service pipewire-pulse.service wireplumber.service
   pkill -9 -x pipewire; pkill -9 -x pipewire-pulse; pkill -9 -x wireplumber
   /tmp/l2pa_guest mic 14 8 64
   ```

3. In dom0, as the desktop user, restart the audio daemon for the qube:

   ```sh
   pkill -f "pacat-simple-vchan -l <domid> "
   pacat-simple-vchan -l <domid> <qube> &
   ```

4. In dom0, read `/audio-input/<qube>` from QubesDB every 20 ms in the background:

   ```sh
   ( for i in $(seq 1 600); do echo "$(date +%s.%N | cut -c1-14) $(qubesdb-read /audio-input/<qube>)"; sleep 0.02; done ) > qdb.log &
   ```

5. In dom0, attach the microphone and play 3 s of one byte pattern with [`painject.py`](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/7f99c9eb6469e9253d7a97e394a8cd45b6699d3c/proofs/QubesOS__qubes-gui-daemon__198/painject.py). Then detach, wait 2 s, and play 5 s of another pattern:

   ```sh
   qvm-device mic attach <qube> dom0:mic
   sleep 0.5
   python3 painject.py 0x11 3
   qvm-device mic detach <qube> dom0:mic
   sleep 2
   python3 painject.py 0x5a 5
   ```

### Expected behavior

The QubesDB entry should return to `0` right after the detach, and the qube should get none of the second pattern.

### Actual behavior

In all six runs the entry stayed `1` until the test program read fast again, 7.6 to 8.0 s after the detach. Three runs used the slow reader of step 2, and three a reader that read nothing for 14 s. In one slow-reader run the qube got 881,852 bytes of the second pattern, almost all 5 s of it. In the lines below, `x5a` counts those bytes, and `mic-qube` stands for the name of my test qube:

```text
   13:40:04.033 mic detached; qvm-device mic ls shows 0 attachment
   13:40:06.224 injecting 0x5A for 5 s (all of it after detach)
[...]
     RESULT total=2095104 x11=529082 x5a=881852
[...]
   /audio-input/mic-qube values seen:  1 0 ; went to 0 at detach+7693 ms
```

### Additional information

The detach only changes a QubesDB entry that `pacat-simple-vchan`, the dom0 audio daemon, watches. The daemon sends recorded audio to the qube with a write that can block ([code at v4.3.20](https://github.com/QubesOS/qubes-gui-daemon/blob/0542143e1bafbab52230feb8bed8433d86672ff2/pulse/pacat-simple-vchan.c#L396-L405)). While the qube doesn't read, the daemon is stuck in that write and doesn't see the change.

Two [earlier runs](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/68ab4d9afb1947f71e8efa666d96adba5d134486/traces/57-baremetal-pacat-simple-vchan-mic-detach-eavesdropping-pre-and-post.txt) with other reading patterns also delivered audio recorded after the detach. In one of them the qube got it only after the microphone was attached again. In the other the reader stayed slow, and the entry was still `1` when that run ended, 51 s after the detach.

I tested PipeWire in dom0 on a machine without a microphone. The player writes to the default sink, and the daemon records the monitor of that sink.

Proposed fix: QubesOS/qubes-gui-daemon#198. With it the entry was `0` within 2 to 30 ms in four runs, read every 20 ms, and none of them delivered the second pattern.

The fold is the [log](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/7f99c9eb6469e9253d7a97e394a8cd45b6699d3c/proofs/QubesOS__qubes-gui-daemon__198/trace-3-stock-leak.txt) of the run in which the second pattern reached the qube, with `mic-qube` for the name of my test qube. The script prints "stalled reader" for both reader modes. This run used the slow reader. The last line, from the daemon, appears in every run, also with the fix.

<details><summary>Run log: qubes-audio-daemon 4.3.20-1 without the fix, slow reader, microphone detached after 3 s</summary>

```text
{{FOLD}}
```

</details>

Models used: finding by a model not recorded, verification by Gemini 4 Carbon and Claude Opus 5.5, review by {{CRITICS}}, text by Claude Fable 5.2 and Claude Opus 5.5, title by Claude Fable 5.2.

Written with AI assistance.
