### Qubes OS release

R4.3 (`qubes-notification-agent-1.1.2-1.fc44`)

### Brief summary

An application in a qube gets a D-Bus disconnect error when it sends a notification that dom0 rejects, because the qube's notification agent exits. For example, dom0 rejects a notification with the category `x-gnome.music`. In my test, a second notification failed too when I sent it right after the rejected one, but a later one went through.

### Steps to reproduce

In a qube based on `fedora-44-xfce`:

1. Send a notification with the category `x-gnome.music`:

   ```
   gdbus call --session --dest org.freedesktop.Notifications --object-path /org/freedesktop/Notifications --method org.freedesktop.Notifications.Notify test 0 '' 'test 1' 'category x-gnome.music' '[]' "{'category': <'x-gnome.music'>}" 8000
   ```
2. Read the journal of the agent with `journalctl --user -u qubes-notification-agent`.

### Expected behavior

The application gets an error that says the notification was rejected, and the agent keeps running.

### Actual behavior

The agent panics, and the application gets a disconnect error. Output of the command:

```text
Error: GDBus.Error:org.freedesktop.DBus.Error.NoReply: Remote peer disconnected
```

Journal of the agent:

```text
thread 'main' (666) panicked at src/bin/notification-proxy-client.rs:356:63:
not yet implemented
note: run with `RUST_BACKTRACE=1` environment variable to display a backtrace
qubes-notification-agent.service: Scheduled restart job, restart counter is at 1.
```

### Additional information

QubesOS/qubes-notification-proxy#24 fixes this and explains the cause.

<details><summary>Trace: stock agent 1.1.2 on Qubes OS 4.3.2, the rejected notification, one sent right after it and one sent later</summary>

Excerpt of the log linked below. I replaced the names of the test qube and its template, and the application name and summaries of the notifications, with neutral ones.

```text
[11:26:04] dom0: qubes-notification-daemon-1.1.2-1.fc41.x86_64 xfce4-notifyd-0.9.6-1.fc41.x86_64 
[11:26:20] ##### ARM before: qube test-qube, template test-template: qubes-notification-agent-1.1.2-1.fc44.x86_64 59453e84cb62b24c 
[11:26:20] [before] agent before the test: active 664 0 
[11:26:21] [before] $ gdbus call --session --dest org.freedesktop.Notifications --object-path /org/freedesktop/Notifications --method org.freedesktop.Notifications.Notify test 0 '' 'test 1' 'category x-gnome.music' '[]' "{'category': <'x-gnome.music'>}" 8000
      Error: GDBus.Error:org.freedesktop.DBus.Error.NoReply: Remote peer disconnected
      rc=1
[11:26:22] [before] $ gdbus call --session --dest org.freedesktop.Notifications --object-path /org/freedesktop/Notifications --method org.freedesktop.Notifications.Notify test 0 '' 'test 2' 'plain notification right after' '[]' '{}' 8000
      Error: GDBus.Error:org.freedesktop.DBus.Error.NameHasNoOwner: Could not activate remote peer 'org.freedesktop.Notifications': activation request failed: unit is invalid
      rc=1
[11:26:27] [before] agent journal in test-qube:
      Message sent to server
      12 bytes read!
      thread 'main' (666) panicked at src/bin/notification-proxy-client.rs:356:63:
      not yet implemented
      note: run with `RUST_BACKTRACE=1` environment variable to display a backtrace
      qubes-notification-agent.service: Scheduled restart job, restart counter is at 1.
      Starting qubes-notification-agent.service...
      Started qubes-notification-agent.service.
[11:26:28] [before] agent after: active 940 1 
[11:26:30] [before] regression: normal notification 3 s later
      (uint32 2,)
      rc=0
```

Full log: https://github.com/faycalbaklouti/qubes-os-security-lab/blob/f2c4e6f968833cbec709e02bb9919023f586e1aa/proofs/QubesOS__qubes-notification-proxy__24/raw/run-n24.log

</details>

Models used: finding by unknown, verification by Claude Opus 5.5 and Claude Fable 5.2, review by Claude Opus 5.5, GPT 6.3 Astra, Gemini 4 Neon and Gemini 4 Carbon (earlier review: unknown), text by Claude Fable 5.2, model line by Claude Opus 5.5.

Written with AI assistance.
