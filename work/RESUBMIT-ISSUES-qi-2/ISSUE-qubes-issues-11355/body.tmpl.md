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
{{FOLD}}
```

Full log: https://github.com/faycalbaklouti/qubes-os-security-lab/blob/f2c4e6f968833cbec709e02bb9919023f586e1aa/proofs/QubesOS__qubes-notification-proxy__24/raw/run-n24.log

</details>

Models used: finding by unknown, verification by Claude Opus 5.5 and Claude Fable 5.2, review by Claude Opus 5.5, GPT 6.3 Astra and Gemini 4 Neon (earlier review: unknown), text by Claude Fable 5.2.

Written with AI assistance.
