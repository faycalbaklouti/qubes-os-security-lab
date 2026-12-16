A keypress message from the GUI daemon with a keycode of 256 or more makes the Windows GUI agent read past its 256-entry keymap tables. With a large keycode the agent crashes, and the GUI watchdog service restarts it about a second later. This only happens with a GUI daemon that sends such a keycode, and the stock one doesn't, because X11 keycodes stop at 255. So this is defense in depth, not a security fix.

The keypress handler passes the 32-bit keycode from the message to the key synthesis. The key synthesis then indexes the scancode and name tables without checking it.

With this change, the agent ignores a keycode of 256 or more with a warning as soon as it reads the message. That happens before the CapsLock sync, the key synthesis and the Ctrl+Shift+Del check, so an invalid message changes nothing in the qube. Every keycode below 256 is handled as before.

<details><summary><strong>Testing and verification</strong></summary>

I ran this on bare-metal Qubes OS 4.3.2 in a Windows 11 qube with Qubes Windows Tools 4.3.0, replacing only `gui-agent.exe` with an EWDK Release build that had no warnings.
A test build of qubes-guid 4.3.20 sent F12 as keycode 0x41414141.
The stock agent and master built the same way crashed on F12 and were restarted about a second later, while this branch logged a warning and kept running.
In all three runs, Notepad got the text typed before and after F12 and a word typed with CapsLock on.
I didn't test Windows 10, seamless mode or Ctrl+Shift+Del, and the full logs, screenshots and the test daemon's diff are on the proof page: PROOF_URL

</details>

<details><summary>Agent log lines</summary>

Stock, at the F12 time, followed by a new agent log about a second later:

```
ErrUEF: Unhandled exception c0000005 at ...
```

Master built the same way crashed at the same code offset:

```
ErrUEF: Unhandled exception c0000005 at ...
```

This branch logged this line for both the press and the release, and no new agent log started:

```
HandleKeypress: ignoring invalid keycode 0x41414141
```

</details>
