A keypress message with a keycode of 256 or more makes the Windows GUI agent read past its 256-entry keymap tables. With a large keycode the agent crashes, and the GUI watchdog service restarts it about a second later. Only a GUI daemon that sends such a keycode can cause this. The stock daemon doesn't, because X11 keycodes stop at 255, so this is defense in depth.

The keypress handler passes the 32-bit keycode from the message to the key synthesis, and the key synthesis indexes the scancode and name tables without a check.

With this change, `HandleKeypress()` ignores a keycode of 256 or more with a warning, right after it reads the message. The CapsLock sync, the key synthesis and the Ctrl+Shift+Del check don't run for that message, so it changes nothing in the qube. Every keycode below 256 is handled as before.

<details><summary><strong>Testing and verification</strong></summary>

I built it with the EWDK through qubes-builderv2's local Windows build script (Release, `/W4 /WX`), and it built with no warnings. I ran it on Qubes OS 4.3.2 in a Windows 11 qube with Qubes Windows Tools 4.3.0, replacing only `gui-agent.exe`. For the test I used a build of qubes-guid 4.3.20 that sends F12 as keycode 0x41414141. With the stock agent, and with master built the same way, the agent crashed on F12 and was restarted about a second later. With this branch, it logged a warning and kept running. In all three cases, the text I typed into Notepad before and after F12 arrived, and so did a word typed with CapsLock on. I didn't test Windows 10, seamless mode or Ctrl+Shift+Del. Full logs, screenshots and the test daemon's diff are on the proof page: PROOF_URL

</details>

<details><summary>Decisive log lines</summary>

Stock agent, at F12 (a new agent log starts about a second later):
```
07:38:11.066584245 key F12 (sent to the qube as the test keycode)
[20261216.073811.089-6376-E] ErrUEF: Unhandled exception c0000005 at 00007FF6D7D76DD9, flags: 0
[20261216.073811.953-7644-I] LogInit: Log started, module name: gui-agent
```

Master, same build setup (the exception is at the same code offset as stock):
```
07:42:51.385894272 key F12 (sent to the qube as the test keycode)
[20261216.074251.409-6324-E] ErrUEF: Unhandled exception c0000005 at 00007FF78FDC6DD9, flags: 0
[20261216.074252.411-7628-I] LogInit: Log started, module name: gui-agent
```

This branch (once for the press and once for the release, and no new agent log):
```
07:40:30.046143484 key F12 (sent to the qube as the test keycode)
[20261216.074030.111-5840-W] HandleKeypress: ignoring invalid keycode 0x41414141
[20261216.074030.116-5840-W] HandleKeypress: ignoring invalid keycode 0x41414141
```

</details>

Written with AI assistance: AI models found the bug, wrote the patch, the commit message and this text, and ran the builds and the live test on bare-metal Qubes OS 4.3.2, with no step checked by hand.
