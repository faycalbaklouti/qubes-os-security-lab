#!/usr/bin/python3
# Play a 440 Hz tone through pulsesink and pause and resume the same stream,
# as a browser does with a paused video (pulsesink corks the stream on pause).
# Prints a label at each change for the dom0 side to mark the meter log.
# Usage: gstplayer.py PLAY_S PAUSE_S PLAY_S
import sys
import time

import gi

gi.require_version('Gst', '1.0')
from gi.repository import Gst  # noqa: E402

Gst.init(None)
pipe = Gst.parse_launch(
    'audiotestsrc wave=sine freq=440 volume=0.25 is-live=true '
    '! audioconvert ! audioresample ! pulsesink')
play1, pause, play2 = (float(a) for a in sys.argv[1:4])

pipe.set_state(Gst.State.PLAYING)
print('first', flush=True)
time.sleep(play1)
pipe.set_state(Gst.State.PAUSED)
print('first end', flush=True)
time.sleep(pause)
pipe.set_state(Gst.State.PLAYING)
print('second', flush=True)
time.sleep(play2)
print('second end', flush=True)
pipe.set_state(Gst.State.NULL)
