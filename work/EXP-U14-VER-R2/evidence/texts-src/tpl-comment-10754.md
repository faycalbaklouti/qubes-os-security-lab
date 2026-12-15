I tried the steps from this report on Qubes OS 4.3.2 with the devices widget from 4.3.24, the version named above, and from 4.3.26, which has been in the stable repository since July.

With 4.3.24 I see two problems that match what you describe. A new disposable template is listed at first, but drops out of "Attach to new disposable qube" once it has been started and shut down (that is #10618). And a template that was removed stays in the list. Neither happens with 4.3.26: both were fixed by QubesOS/qubes-desktop-linux-manager#293, first released in 4.3.25.

| Step | 4.3.24-1 | 4.3.26-1 |
|---|---|---|
| Create a qube, tick "Disposable template" in its Qube Settings, OK | listed | listed |
| Start it once and shut it down | no longer listed | listed |
| Remove a disposable template | still listed | gone |

What I could not reproduce on either version is a new template that never shows up: in every run the widget received `property-set:template_for_dispvms` from qubesd and listed the template right away.

@GammaSQ, does it still happen for you with 4.3.26?

The widget menu after the last two steps; `e2e-u14-dvm3` was started and shut down, and `e2e-u14-dvm4` was removed. 4.3.24, then 4.3.26:

![4.3.24: the removed e2e-u14-dvm4 is still offered and e2e-u14-dvm3 is missing](PROOF_RAW/shots/rerun-4.3.24-after-start-shutdown-and-removal.png)

![4.3.26: e2e-u14-dvm3 is offered and e2e-u14-dvm4 is gone](PROOF_RAW/shots/rerun-4.3.26-after-start-shutdown-and-removal.png)

This ran with the official packages on a nested Qubes OS 4.3.2 system; a script made the qubes and opened the widget menu with real pointer input. Commands, full logs and more screenshots: [README.md](PROOF_BLOB/README.md)

<details><summary>What the widget lists after each step, 4.3.24-1</summary>

```
{{L logs/rerun-2026-12-14/report-steps-4.3.24.log}}
```

</details>

<details><summary>The same steps, 4.3.26-1</summary>

```
{{L logs/rerun-2026-12-14/report-steps-4.3.26.log}}
```

</details>

Written with AI assistance.
