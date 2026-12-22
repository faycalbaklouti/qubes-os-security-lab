# XenStore console excerpts

These excerpts show the [privileged dom0 crash](README.md) on four boots. They contain the unchanged output lines, without the fault-triggering requests or lab identifiers.

## Run 1: CLI

Before the crash:

```text
dom0_ksm_run=0
      Tasks: 1 (limit: 2228)
```

After the crash:

```text
      Tasks: 0 (limit: 2228)
[   48.183235] xenstored[676]: segfault at 14 ip 0000563a761283d3 sp 00007ffc39de5040 error 4 in xenstored[d3d3,563a7611e000+11000] likely on CPU 0 (core 0, socket 0)
POST_TRIGGER_XENSTORE_LS_RC=124
```

## Run 2: CLI

Before the crash:

```text
dom0_ksm_run=0
      Tasks: 1 (limit: 2228)
t1-ctrl = "control-ok" . . . . . . . . . . . . . . . . . . .  (n0,r1)
```

After the crash:

```text
      Tasks: 0 (limit: 2228)
[    8.809203] xenstored[675]: segfault at 14 ip 0000565438bdf3d3 sp 00007ffe794a3c30 error 4 in xenstored[d3d3,565438bd5000+11000] likely on CPU 2 (core 2, socket 0)
POST_TRIGGER_XENSTORE_LS_RC=124
```

## Run 3: CLI

Before the crash:

```text
dom0_ksm_run=0
      Tasks: 1 (limit: 2228)
t1-ctrl = "control-ok" . . . . . . . . . . . . . . . . . . .  (n0,r1)
```

After the crash:

```text
      Tasks: 0 (limit: 2228)
[    8.760686] xenstored[671]: segfault at 14 ip 000056386e21d3d3 sp 00007ffc6995de80 error 4 in xenstored[d3d3,56386e213000+11000] likely on CPU 0 (core 0, socket 0)
POST_TRIGGER_XENSTORE_LS_RC=124
```

## Run 4: Client library

Before the crash:

```text
dom0_ksm_run=0
      Tasks: 1 (limit: 2228)
t1-ctrl = "control-ok" . . . . . . . . . . . . . . . . . . .  (n0,r1)
```

After the crash:

```text
      Tasks: 0 (limit: 2228)
[   34.405649] xenstored[671]: segfault at 14 ip 000055f26c9813d3 sp 00007fff9c1f51b0 error 4 in xenstored[d3d3,55f26c977000+11000] likely on CPU 3 (core 3, socket 0)
POST_TRIGGER_XENSTORE_LS_RC=124
```

Written with AI assistance: AI ran the live tests and selected, checked, and reviewed these excerpts.
