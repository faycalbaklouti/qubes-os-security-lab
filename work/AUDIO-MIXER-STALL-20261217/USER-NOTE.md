# Qube audio silent after idle: what to try, and what to send back

I couldn't make it happen in the lab. I used a bare-metal Qubes OS 4.3.2 machine with a virtual sound card in dom0. Qube audio came back every time after silence or a pause, in 18 runs with gaps from 0.3 seconds to 5 minutes. They covered Fedora 44 and Debian 13 qubes, a browser-style pause, two qubes and a paused qube. I also tried a virtual Qubes OS 4.3.2 machine with an emulated Intel HD Audio card, driven by the same driver as yours, and the sound came back there too after 20 and 60 seconds.

But the emulated card has no power saving of its own, so the one part I still couldn't test is what your card, the HDA Intel PCH, does when it powers down. That part is the most likely place for the fault. Opening the audio mixer does one thing that nothing else does: its level meters start your card's playback side and its input side at the same time. So if part of the card stays asleep after a pause, the mixer wakes it.

## Workaround to try now

This keeps dom0's sound card open between sounds, so it never goes to sleep. Run it in a dom0 terminal as your normal user:

```
mkdir -p ~/.config/wireplumber/wireplumber.conf.d
cat > ~/.config/wireplumber/wireplumber.conf.d/51-no-suspend.conf <<'EOF'
monitor.alsa.rules = [
  {
    matches = [ { node.name = "~alsa_output.*" } ]
    actions = { update-props = { session.suspend-timeout-seconds = 0 } }
  }
]
EOF
systemctl --user restart wireplumber
```

After the restart, play something in a qube once. To check it, wait 15 seconds after the sound stops and run the command below. It should print `state: RUNNING`, not `closed`. That's what the lab showed, and sound after a pause still worked.

```
grep -H -E 'closed|state' /proc/asound/card*/pcm0p/sub0/status
```

The cost is that dom0 keeps the card running all the time, which uses a little more power. To undo it:

```
rm ~/.config/wireplumber/wireplumber.conf.d/51-no-suspend.conf
systemctl --user restart wireplumber
```

If that doesn't help, also stop the card's own power saving until the next reboot. On the emulated card this kept the codec powered while the card was closed, but I couldn't try it on real HDA hardware. The second line undoes it.

```
echo 0 | sudo tee /sys/module/snd_hda_intel/parameters/power_save
echo 1 | sudo tee /sys/module/snd_hda_intel/parameters/power_save
```

## When it happens again, before opening the mixer

First save the state in a dom0 terminal. Don't open the codec files in `/proc/asound` before the steps below: reading them powers the codec up, which can bring the sound back by itself and hide what failed. This block reads the power state from `/sys` instead, which leaves the card alone.

```
f=~/audio-stall-$(date +%H%M%S).txt
{ wpctl status
  grep -H . /proc/asound/card*/pcm*p/sub0/status; sleep 1; grep -H . /proc/asound/card*/pcm*p/sub0/status
  grep -H . /sys/bus/hdaudio/devices/*/power/runtime_status /sys/class/sound/card*/device/power/runtime_status
  cat /sys/module/snd_hda_intel/parameters/power_save
  grep -a -E '^ *[0-9]{10}\.[0-9]{6} ' ~/.xsession-errors | tail -n 30
  journalctl --user -u pipewire -u pipewire-pulse -u wireplumber --since -30min --no-pager | tail -n 40
} > "$f" 2>&1; echo "saved $f"
```

Then try these one at a time, and stop at the first one that brings the qube's sound back.

1. Play a voice from dom0 itself. Do you hear it, and does the qube's sound come back?

   ```
   aplay -D pipewire /usr/share/sounds/alsa/Front_Center.wav
   ```

2. Start the card's input for 3 seconds, which is the other half of what the mixer does.

   ```
   arecord -D pipewire -d 3 -f S16_LE -c 2 -r 48000 /dev/null
   ```

3. Mute and unmute the card once. If your card isn't called PCH, the list of sound cards shows its name.

   ```
   cat /proc/asound/cards
   amixer -c PCH set Master toggle; amixer -c PCH set Master toggle
   ```

Each answer points at a different part, and that decides where a fix belongs:

| What happens | Where the fault is |
|---|---|
| You hear step 1 but the qube stays silent | the qube's audio stream in dom0, which is Qubes code |
| Step 1 is silent too, and it brings the qube back | the card doesn't wake for a qube's stream after idle |
| Only step 2 or the mixer brings it back | waking the card's input wakes the whole card |
| Step 3 brings it back | the card loses its volume or amplifier state while it sleeps |

Please send the saved file and which step worked.

Written with AI assistance (lab runs and this note by Claude Opus 5.5, tried on an emulated HDA card but not on real HDA hardware).
