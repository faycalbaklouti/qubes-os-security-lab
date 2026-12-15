# OpenBSD template, drop 1: on a slow host the install leaves a template that `qvm-run` cannot reach

Kind: bug, low. Not a security issue. Kept as a tracker note.

## What breaks

`qvm-template install openbsd-8` starts the new template once. If OpenBSD has not brought up the qrexec agent within
the template's `qrexec_timeout`, dom0 kills the template and removes its `qrexec` feature again, although the
package's `template.conf` asked for `qrexec=1`. The install still ends with exit code 0.

After that, the guide's next commands do not work: `qvm-start openbsd-8` returns at once without waiting for the
agent, and `qvm-run` fails because dom0 starts no qrexec daemon for a qube without the feature.

The tester guide expects a different, harmless message at this point (`qubes.PostInstall service failed`) and says
the template "still gets its features". That holds only when the start itself succeeds within the timeout.

## How to see it

Nested Qubes OS 4.3.2 lab (KSM on at L0, so boots are slower than on real hardware), dom0
`qubes-core-admin-client-4.3.36`, package `qubes-template-openbsd-8-8.0.1-1`. dom0 waited 120 s for the agent
here. Qubes' built-in default (`default_qrexec_timeout`) is 60 s, so a stock dom0 waits half as long. An OpenBSD
qube needed 166 to 263 s to bring up the agent in this lab (six starts), so the guide's 240 s was not always
enough here.

```
$ qvm-template install openbsd-8
Installing template 'openbsd-8'...
[rc=0] elapsed 670 s

qubesd: ERROR: vm.openbsd-8: Start failed: Cannot connect to qrexec agent for 120 seconds, see /var/log/xen/console/guest-openbsd-8.log for details

$ qvm-features openbsd-8        # no qrexec line
gui                   1
...
$ qvm-prefs openbsd-8 memory 2048
$ qvm-prefs openbsd-8 qrexec_timeout 240
$ qvm-start openbsd-8
qvm-start returned after 9 s
$ qvm-run -p -u root openbsd-8 uname -a
qrexec-client: connect /var/run/qubes/qrexec.openbsd-8: No such file or directory
[rc=125]
```

With the feature set by hand and the guide's 240 s, the same template started in 172 s and everything after that
worked:

```
$ qvm-shutdown --wait openbsd-8
$ qvm-features openbsd-8 qrexec 1
$ qvm-start openbsd-8           # start took 172 s
```

The cause is in dom0's `qvm_template_postprocess.py` (`call_postinstall_service`): it sets `qrexec` before the
start and deletes it when the start raises. That is Qubes behaviour, not the template's; the template only meets it
because an OpenBSD HVM qube needs longer than the default timeout to boot.

## What would help

Two lines in the tester guide, after the install step:

```
qvm-features openbsd-8 qrexec        # prints 1; if it prints nothing, the first start timed out:
qvm-features openbsd-8 qrexec 1
```

or tell testers to install with `qvm-template install --skip-start openbsd-8`, then set `memory`, `qrexec_timeout`
and `qvm-features openbsd-8 qrexec 1` before the first start. Not tried here: `--skip-start` skips the feature
requests of the first start, which the template repeats at every boot anyway (`qubes-readvertise`).

## Related gap in the guide

Check 4 of the guide (`qvm-copy` from the OpenBSD qube) needs root for the qrexec call. As a normal user it works
only after `qvm-service <qube> qubes-user-doas on` in dom0 and a restart of the qube; the guide does not say so.

```
obsd-test$ qvm-copy --without-progress ~/note.txt          # as shipped
doas: doas is not enabled, /etc/doas.conf: No such file or directory
qvm-copy rc=1

$ qvm-service obsd-test qubes-user-doas on                  # dom0, then restart the qube
obsd-test$ qvm-copy --without-progress ~/note2.txt
qvm-copy rc=0
linux-test$ cat ~/QubesIncoming/obsd-test/note2.txt
from-openbsd
```

The same service is what window icons need (`qubes-icon-sender` logs the same doas error without it). With the
service on, the user still gets no shell as root: `doas -n /bin/ksh -c id` and any other qrexec call are refused
("Operation not permitted"), and the wrapper rejects a bad target name.

## Evidence

- `logs/10-live-install.log`: the install, the qubesd error, the features before and after.
- `logs/11-live-guide-as-written.log`: the failing `qvm-run`, then the manual fix.
- `logs/14-live-filecopy.log`, `logs/18-live-services-on.log`: `qvm-copy` as the user without and with the service.
- Tier: live, nested Qubes OS 4.3.2 (KSM on at L0). Timing differs on real hardware; whether a stock 60 s timeout
  is enough there was not measured.
