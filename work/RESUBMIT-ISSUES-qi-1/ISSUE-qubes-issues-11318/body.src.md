### Qubes OS release

R4.3 (`qubes-core-dom0` 4.3.53-1)

### Brief summary

A compromised named disposable can get network access through its net qube after qubesd restarts, even when its disposable template has a firewall rule that drops everything. After the restart, the disposable lists the default `accept` rule instead of the rules it copied from its disposable template. Its net qube applies that rule when the disposable next starts. I tested this with `systemctl restart qubesd`, and the named disposable reached a web server outside Qubes OS on its next start. Disposable templates allow all traffic by default, so only users who restrict traffic on a disposable template are affected.

### Steps to reproduce

Replace `SERVER` with the address of a web server outside Qubes OS that listens on port 18080. In dom0:

1. Create a disposable template whose only firewall rule is `drop`, and create a named disposable from it. Then list the rules of the disposable and the files of both qubes:

   ```sh
   qvm-create --class AppVM --template fedora-44-xfce --label red --property netvm=sys-firewall --property template_for_dispvms=True fw-dvm
   qvm-firewall fw-dvm add drop
   qvm-firewall fw-dvm del --rule-no 0
   qvm-create --class DispVM --template fw-dvm --label red fw-named
   qvm-firewall fw-named list
   ls -la /var/lib/qubes/appvms/fw-dvm/ /var/lib/qubes/appvms/fw-named/
   ```

2. Start `fw-named`, send a request to the server, then shut the disposable down:

   ```sh
   qvm-start fw-named
   qvm-run -p fw-named 'curl -s -m 10 -o /dev/null -w "HTTP=%{http_code}\n" http://SERVER:18080/'
   qvm-shutdown --wait fw-named
   ```

3. Restart qubesd, then list the rules and the files of `fw-named`:

   ```sh
   sudo systemctl restart qubesd
   qvm-firewall fw-named list
   ls -la /var/lib/qubes/appvms/fw-named/
   ```

4. Start `fw-named` and send the request again:

   ```sh
   qvm-start fw-named
   qvm-run -p fw-named 'curl -s -m 10 -o /dev/null -w "HTTP=%{http_code}\n" http://SERVER:18080/'
   ```

### Expected behavior

After the restart, the named disposable still lists the `drop` rule, and the request in step 4 doesn't reach the server.

### Actual behavior

After the restart, the named disposable listed `accept`. Its directory had no `firewall.xml` before or after the restart. Of the requests in steps 2 and 4, only the one after the restart reached the server. Output of steps 2 to 4 in my run, where `SERVER` was 10.0.2.2 and each request used its own path:

```text
$ qvm-run -p fw-named 'curl -s -m 10 -o /dev/null -w "HTTP=%{http_code}\n" http://10.0.2.2:18080/dispfw-base'
HTTP=000
[...]
$ qvm-firewall fw-named list
NO  ACTION  HOST  PROTOCOL  PORT(S)  SPECIAL TARGET  ICMP TYPE  EXPIRE  COMMENT
0   accept  -     -         -        -               -          -       -
[...]
$ qvm-run -p fw-named 'curl -s -m 10 -o /dev/null -w "HTTP=%{http_code}\n" http://10.0.2.2:18080/dispfw-after-restart'
HTTP=200
```

### Additional information

qubesd copies the rules of the disposable template before it creates the disposable's directory ([code at v4.3.53](https://github.com/QubesOS/qubes-core-admin/blob/16d5a7333423497c0dcfd4ced50a69e958b0743b/qubes/vm/dispvm.py#L397)), and it doesn't save them when it creates the directory. So after a restart, qubesd has only the default rule for the disposable.

A reboot restarts qubesd too, so it will probably have the same effect. I didn't test a reboot.

Workaround: set the rules on the named disposable itself with `qvm-firewall`. The end of the trace shows that they then survive a qubesd restart.

Fix: QubesOS/qubes-core-admin#1000. That PR also tests a backup and restore. On the stock package, the restored named disposable still listed `drop` but had no `firewall.xml`. That test didn't check network access.

The trace below is an excerpt of my run ([full file](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/d99ad3fbd31c8735d513987f80ec8c77890721b6/traces/10-live-named-disposable-firewall-after-qubesd-restart.txt)). The trace also shows two preloaded disposables that stayed paused across the restart. They listed `accept` afterwards, but sys-firewall kept their `drop` rule. A request from one of them didn't reach the server. In the output above and in the trace, I changed the qube names to those of the steps. In the trace I also shortened two file paths and wrote `server` for the machine outside Qubes OS.

<details><summary>Trace: stock qubes-core-dom0 4.3.53 on Qubes OS 4.3.2 in a virtual machine, qubesd restarted while the named disposable was shut down</summary>

```text
@@TRACE@@
```

</details>

Models used: finding by Gemini 4 Carbon, verification by Kimi K3, review by Claude Opus 5.5, GPT 6.3 Astra, Gemini 4 Neon and Claude Fable 5.2, text by Claude Opus 5.5 and Claude Fable 5.2 (title first written by Gemini 4 Neon).

Written with AI assistance.
