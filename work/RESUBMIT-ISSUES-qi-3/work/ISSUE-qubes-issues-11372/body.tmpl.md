### Qubes OS release

Qubes OS 4.3.2 (`qubes-core-dom0` 4.3.53-1)

### Brief summary

An attacker who runs code in a preloaded disposable can still reach network destinations that the user blocked on its disposable template after it was preloaded. The net qube keeps the old firewall rules for that disposable, and qubesd hands it out for the next request. Only disposables that were already preloaded when the rules changed are affected. Initial setup [preselects](https://github.com/QubesOS/qubes-anaconda-addon/blob/d19b7de1a14db30e59918a16077499faa7c2bb16/org_qubes_os_initial_setup/gui/spokes/qubes_os.py#L623) preloaded disposables when Xen reports [at least 15 GB of memory](https://github.com/QubesOS/qubes-anaconda-addon/blob/d19b7de1a14db30e59918a16077499faa7c2bb16/org_qubes_os_initial_setup/utils.py#L185-L194). I tested this with two preloaded disposables. After I replaced `accept` with `drop` on the template, their requests still reached a web server outside Qubes OS.

### Steps to reproduce

Use a test system, because the steps change the default disposable template, here `default-dvm`. It must have only its default `accept` rule. Replace `SERVER` with the address of a web server outside Qubes OS that listens on port 18080. In dom0:

1. Set the number of preloaded disposables to 2:

   ```sh
   qvm-features dom0 preload-dispvm-max 2
   ```

2. Wait until this command lists two names, and until `qvm-features <name> preload-dispvm-completed` prints 1 for both:

   ```sh
   qvm-features default-dvm preload-dispvm
   ```

3. Replace the rules of the template with a single `drop` rule:

   ```sh
   qvm-firewall default-dvm add drop
   qvm-firewall default-dvm del --rule-no 0
   ```

4. List the rules of each preloaded disposable:

   ```sh
   qvm-firewall <name> list
   ```

5. Send a request from a new disposable, three times:

   ```sh
   qvm-run --dispvm=default-dvm -p 'qubesdb-read /name; curl -s -m 10 -o /dev/null -w "HTTP=%{http_code}\n" http://SERVER:18080/'
   ```

### Expected behavior

All three requests should fail.

### Actual behavior

In step 4, both preloaded disposables still listed `accept`. They sent the first two requests, and both reached the server. A newly started disposable sent the third request, and it failed. Output of the three requests in my run:

```text
disp4710
HTTP=200
[...]
disp4311
HTTP=200
[...]
disp7143
HTTP=000
```

### Additional information

qubesd checks whether a preloaded disposable is outdated by comparing volumes and properties with its disposable template ([preload check at v4.3.53](https://github.com/QubesOS/qubes-core-admin/blob/16d5a7333423497c0dcfd4ced50a69e958b0743b/qubes/vm/dispvm.py#L449-L481)). It doesn't compare firewall rules or tags.

Tags go stale the same way. In the test of the proposed fix, the package without the fix handed out a preloaded disposable that lacked a tag just added to the template. I didn't test a policy rule that uses such a tag.

Workaround, tested for the default disposable template: run `qvm-features dom0 preload-dispvm-max 0`, wait until `qvm-features default-dvm preload-dispvm` prints nothing, and set the value back. In my run none of the three requests reached the server after that. A disposable template that is not the default one uses its own `preload-dispvm-max`.

Proposed fix: QubesOS/qubes-core-admin#1015.

The fold is an excerpt of my run, up to the third request ([full file](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/d99ad3fbd31c8735d513987f80ec8c77890721b6/traces/09-live-preloaded-disposables-keep-old-firewall.txt)). In it I replaced my test label with `preload` in request names and file names and shortened the path of the server log. I also wrote `server` and `test system` for the two machines. `[...]` marks cuts: the set-up of the server with its control request, the packet lines of the first two requests, and the rest of the run. The one packet line counted for the third request belongs to an earlier connection.

<details><summary>Run log: Qubes OS 4.3.2, qubes-core-dom0 4.3.53-1, two preloaded disposables and a firewall change on their template</summary>

```text
{{FOLD}}
```

</details>

Models used: finding by a model not recorded, verification by Claude Fable 5.2, Gemini 4 Carbon and Claude Opus 5.5, review by {{CRITICS}}, text by Claude Fable 5.2 and Claude Opus 5.5, title by Claude Fable 5.2.

Written with AI assistance.
