Title: fleet: outside_dependants() omits qmcp-hubblind on hub qube-manage proposals [bug:low]

`fleet.outside_dependants()` prevents the operator from accepting a hub `qube-manage` proposal on a template that qubes the hub does not operate depend on, because un-guarding that template gives the hub root in every qube built on it. At `dom0/qmcp/fleet.py:2484`, it checks `core.UMBRELLA not in tags or core.GUARDED in tags` and omits `projects.HUBBLIND`. A hidden anonymous project's lead and workers wear `ai-managed` and `qmcp-hubblind` without `qmcp-guarded`, so a hub `qube-manage` proposal for a guarded template used only by a hidden project is not refused by `qmcp proposal show` or `qmcp proposal accept`.

Impact is low because accepting still requires the operator's second tick and the anonymity gate stops the hidden project immediately afterward (though if the hidden project is currently not green, `_would_stop()` skips it and omits the gate warning in the second tick). Still, it's a one-line gap in the exact guard meant to prevent accidentally handing the hub root in templates used by qubes it doesn't operate.

Reproduced live on Qubes OS 4.3.2 (`qubes-core-dom0-4.3.53-1`, Xen 4.19.6, KSM off) with `qubes-mcp` 1.2.0 (`9bf3b7d`):

```
# Guarded template ai-tpl-hid used only by hidden anonymous project p03's lead:
# Hub submits qube-manage for ai-tpl-hid.
# Before (9bf3b7d):
qmcp proposal show 1 --json    # plan=null (no refusal)
qmcp proposal accept 1 ...     # rc=0: "ai-tpl-hid: managed" (qmcp-guarded stripped)

# After adding `or projects.HUBBLIND in tags` to fleet.outside_dependants():
qmcp proposal show 2 --json    # plan="ai-tpl-hid is the template of qubes the hub does not operate ..."
qmcp proposal accept 2 ...     # rc=1: "proposal 2: failed" (qmcp-guarded kept)
# Control: qube-manage on an unused guarded template still succeeds (rc=0).

# Reverted (9bf3b7d):
qmcp proposal accept 4 ...     # rc=0: qmcp-guarded stripped again
```

Fix: add `or projects.HUBBLIND in tags` in `dom0/qmcp/fleet.py:2484`. I have the one-line patch and a regression test ready if you'd like a PR.

Written with AI assistance.
