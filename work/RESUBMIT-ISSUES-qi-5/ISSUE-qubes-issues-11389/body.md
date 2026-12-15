### Qubes OS release

R4.3 (`qubes-mgmt-salt-dom0-virtual-machines` 4.3.19-1)

### Brief summary

Salt fails to render the `sys-gui-vnc` pillar in dom0 when the first member of the qubes group has a locked password field such as `!!`. With an empty password field, the pillar gets the hash of the password `123456`.

### Steps to reproduce

Run these steps as root in dom0. Step 3 binds a test file over `/etc/shadow` in a private mount namespace, so Salt doesn't read the real file and no account changes.

1. Enable the pillar top. If `/srv/pillar/_tops/base/` already lists `qvm.sys-gui-vnc.top`, it is enabled: skip this step and the cleanup in step 4:

   ```sh
   qubesctl top.enable qvm.sys-gui-vnc pillar=true
   ```

2. Write a test file with a locked password for the first member of the qubes group:

   ```sh
   u=$(getent group qubes | cut -d: -f4 | cut -d, -f1)
   printf 'root:*:20000:0:99999:7:::\n%s:!!:20000:0:99999:7:::\n' "$u" > /run/shadow-test
   chmod 600 /run/shadow-test
   ```

3. Read the pillar value with the test file in place:

   ```sh
   unshare -m bash -c 'mount --bind /run/shadow-test /etc/shadow && qubesctl --show-output pillar.get qvm:sys-gui-vnc-vm:password-hash'
   ```

4. Clean up:

   ```sh
   rm -f /run/shadow-test
   qubesctl top.disable qvm.sys-gui-vnc pillar=true
   ```

### Expected behavior

`pillar.get` prints `!!`, the field from the test file.

### Actual behavior

The pillar fails to render:

```text
salt.exceptions.SaltRenderError: did not find expected tag URI
[CRITICAL] Pillar render error: Rendering SLS 'qvm.sys-gui-vnc' failed. Please see master log for details.
```

With an empty password field (step 2 without the `!!`), the command prints the hash of `123456`:

```text
$1$eByLDWM4$RgCTKI9aKAsNSbKopFSZ11
```

### Additional information

The [`sys-gui-vnc` pillar](https://github.com/QubesOS/qubes-mgmt-salt-dom0-virtual-machines/blob/823040c351e11457354cc77341d99be059f5213c/pillar/qvm/sys-gui-vnc.sls#L4-L21) writes the hash into YAML without quotes. YAML reads a leading `!` as a tag and a leading `*` as an alias. So a locked hash (`!$6$...`) or a `*` field fails to render too, as the [test record](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/c84ea573daa4da5c63a3a0e43e673b6e66fe322f/proofs/QubesOS__qubes-mgmt-salt-dom0-virtual-machines__101/README.md) of the fix shows. The `sys-gui-gpu` pillar has the same lines.

QubesOS/qubes-mgmt-salt-dom0-virtual-machines#101 quotes the hash and gives `!` for an empty field. In the same record, `pillar.get` prints every locked or `*` field as it is with the PR.

The `123456` hash is deliberate: a comment in the file calls it the default password. `!` is also what the state applied in the `sys-gui-vnc` qube uses when the pillar has no value. Should an empty field give `!`? Related: QubesOS/qubes-issues#6740.

In that record, the pillar computed for the `sys-gui-vnc` qube had no `password-hash` key with either the stock or the fixed pillar file, because the pillar top assigns that file to dom0 only. So I haven't seen the `123456` hash reach the qube.

<details><summary>Steps 1 to 3, the same with an empty field, then step 4, on a Qubes OS 4.3.2 test install in a VM, stock 4.3.19-1 (14 Dec 2026)</summary>

[Record of this run](PROOF_URL), with the raw log.

```text
== 2026-12-14T20:50:54Z sys-gui-vnc pillar with a locked or empty password field (qubes-issues#11389)
Qubes release 4.3.2 (R4.3) kernel 6.18.66-2.qubes.fc41.x86_64 xen 4.19.6
qubes-mgmt-salt-dom0-virtual-machines-4.3.19-1.fc41.noarch
salt-3007.15-2.fc41.noarch
rpm -V qubes-mgmt-salt-dom0-virtual-machines: rc=0
pillar tops before: qvm.disposable-preload.top qvm.disposable-sys-firewall.top qvm.disposable-sys-usb.top qvm.top 

######## steps as written in the issue

$ qubesctl top.enable qvm.sys-gui-vnc pillar=true
local:
    ----------
    qvm.sys-gui-vnc.top:
        ----------
        status:
            enabled

$ u=$(getent group qubes | cut -d: -f4 | cut -d, -f1)

$ printf 'root:*:20000:0:99999:7:::\n%s:!!:20000:0:99999:7:::\n' "$u" > /run/shadow-test

$ chmod 600 /run/shadow-test

$ unshare -m bash -c 'mount --bind /run/shadow-test /etc/shadow && qubesctl --show-output pillar.get qvm:sys-gui-vnc-vm:password-hash'
[CRITICAL] Rendering SLS 'qvm.sys-gui-vnc' failed, render error:
did not find expected tag URI
Traceback (most recent call last):
  File "/usr/lib/python3.13/site-packages/salt/renderers/yaml.py", line 62, in render
    data = yamlloader.load(yaml_data, Loader=get_yaml_loader(argline))
  File "/usr/lib/python3.13/site-packages/salt/utils/yamlloader.py", line 158, in load
    return yaml.load(stream, Loader=Loader)
           ~~~~~~~~~^^^^^^^^^^^^^^^^^^^^^^^
  File "/usr/lib64/python3.13/site-packages/yaml/__init__.py", line 81, in load
    return loader.get_single_data()
           ~~~~~~~~~~~~~~~~~~~~~~^^
  File "/usr/lib64/python3.13/site-packages/yaml/constructor.py", line 49, in get_single_data
    node = self.get_single_node()
  File "yaml/_yaml.pyx", line 673, in yaml._yaml.CParser.get_single_node
  File "yaml/_yaml.pyx", line 687, in yaml._yaml.CParser._compose_document
  File "yaml/_yaml.pyx", line 731, in yaml._yaml.CParser._compose_node
  File "yaml/_yaml.pyx", line 845, in yaml._yaml.CParser._compose_mapping_node
  File "yaml/_yaml.pyx", line 731, in yaml._yaml.CParser._compose_node
  File "yaml/_yaml.pyx", line 845, in yaml._yaml.CParser._compose_mapping_node
  File "yaml/_yaml.pyx", line 731, in yaml._yaml.CParser._compose_node
  File "yaml/_yaml.pyx", line 845, in yaml._yaml.CParser._compose_mapping_node
  File "yaml/_yaml.pyx", line 694, in yaml._yaml.CParser._compose_node
  File "yaml/_yaml.pyx", line 860, in yaml._yaml.CParser._parse_next_event
yaml.scanner.ScannerError: while parsing a tag
  in "<unicode string>", line 19, column 24
did not find expected tag URI
  in "<unicode string>", line 19, column 26

During handling of the above exception, another exception occurred:

Traceback (most recent call last):
  File "/usr/lib/python3.13/site-packages/salt/pillar/__init__.py", line 964, in render_pstate
    state = compile_template(
        fn_,
    ...<7 lines>...
        **defaults,
    )
  File "/usr/lib/python3.13/site-packages/salt/template.py", line 100, in compile_template
    ret = render(input_data, saltenv, sls, **render_kwargs)
  File "/usr/lib/python3.13/site-packages/salt/loader/lazy.py", line 190, in __call__
    ret = self.loader.run(run_func, *args, **kwargs)
  File "/usr/lib/python3.13/site-packages/salt/loader/lazy.py", line 1503, in run
    return self._last_context.run(self._run_as, _func_or_method, *args, **kwargs)
           ~~~~~~~~~~~~~~~~~~~~~~^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^
  File "/usr/lib/python3.13/site-packages/salt/loader/lazy.py", line 1518, in _run_as
    ret = _func_or_method(*args, **kwargs)
  File "/usr/lib/python3.13/site-packages/salt/renderers/yaml.py", line 66, in render
    raise SaltRenderError(err_type, line_num, exc.problem_mark.buffer)
salt.exceptions.SaltRenderError: did not find expected tag URI
[CRITICAL] Pillar render error: Rendering SLS 'qvm.sys-gui-vnc' failed. Please see master log for details.
local:

######## the same with an empty password field

$ printf 'root:*:20000:0:99999:7:::\n%s::20000:0:99999:7:::\n' "$u" > /run/shadow-test

$ unshare -m bash -c 'mount --bind /run/shadow-test /etc/shadow && qubesctl --show-output pillar.get qvm:sys-gui-vnc-vm:password-hash'
local:
    $1$eByLDWM4$RgCTKI9aKAsNSbKopFSZ11

######## cleanup

$ rm -f /run/shadow-test

$ qubesctl top.disable qvm.sys-gui-vnc pillar=true
local:
    ----------
    disabled:
        - qvm.sys-gui-vnc.top

pillar tops after: qvm.disposable-preload.top qvm.disposable-sys-firewall.top qvm.disposable-sys-usb.top qvm.top 
rpm -V qubes-mgmt-salt-dom0-virtual-machines: rc=0
== 2026-12-14T20:51:03Z DONE
```

</details>

Models used: finding by unknown, verification by Claude Opus 5.5 and Claude Fable 5.2, review by GPT 6.3 Astra, Gemini 4 Neon, Claude Opus 5.5, Claude Fable 5.2 and Gemini 4 Carbon, text by Claude Fable 5.2 and Claude Opus 5.5, title wording by Gemini 4 Neon.

Written with AI assistance.
