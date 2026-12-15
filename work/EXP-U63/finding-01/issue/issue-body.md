### Qubes OS release

R4.4 development build with `qubes-core-dom0` 4.4.1-1.99. The package is built from `main` at `fb2b66d8`. `qubes-core-admin-addon-whonix` is 4.4.0-1.4 and `qubes-core-admin-addon-kicksecure` is 4.3.2-1.6.

### Brief summary

A compromised Whonix-Workstation qube can get the system time once an administrator changes its template to a non-Whonix one while it runs. The qube keeps running Whonix until it shuts down. But the Whonix add-on removes the `anon-vm` and `sdwdate-gui-client` tags of the qube at once, so the dom0 policy rules that match those tags no longer apply to requests from the qube. Before the change, dom0 denied the qube's time request and its request to open a URL in a non-Whonix qube. Now dom0 allows the time request and asks for confirmation before opening the URL. I reproduced both requests live. I didn't demonstrate a Tor bypass or an IP address leak.

### Steps to reproduce

Use an R4.4 installation with `anon-whonix` based on `whonix-workstation-18`. It also needs a non-Whonix qube named `personal` and the `fedora-44-xfce` template.

1. In dom0, start the qube: `qvm-start anon-whonix`
2. In dom0, list its tags: `qvm-tags anon-whonix list`
3. In a terminal in `anon-whonix`, ask for the system time: `qrexec-client-vm @default qubes.GetDate`
4. In the same terminal, try to open a URL in `personal`: `qvm-open-in-vm personal https://example.org`
5. In dom0, change the template while the qube runs: `qvm-prefs anon-whonix template fedora-44-xfce`
6. In dom0, check the template in use: `qvm-prefs anon-whonix active_template`
7. Repeat steps 2 to 4. Click Cancel when dom0 asks for confirmation.
8. In dom0, set the template back: `qvm-prefs anon-whonix template whonix-workstation-18`

### Expected behavior

While `anon-whonix` still runs on the Whonix template, it keeps both tags, and dom0 refuses the requests in steps 3 and 4. The template change takes effect at shutdown (#8070). For that reason, QubesOS/qubes-core-admin-addon-whonix#31 and QubesOS/qubes-core-admin-addon-kicksecure#3 changed the add-ons to follow the active template.

### Actual behavior

Step 6 still shows `whonix-workstation-18`. But in step 7 the tag list no longer has `anon-vm` or `sdwdate-gui-client`. The time request now returns a timestamp, and the URL request brings up the dom0 confirmation prompt. The policy daemon log in dom0 shows the four decisions. The last one is my click on Cancel:

```
2026-12-15T06:07:14+00:00 dom0 qrexec-policy-daemon[2242]: qrexec: qubes.GetDate: anon-whonix -> @default: denied: denied by policy /etc/qubes/policy.d/90-default.policy:34
2026-12-15T06:07:17+00:00 dom0 qrexec-policy-daemon[2242]: qrexec: qubes.OpenURL: anon-whonix -> personal: denied: denied by policy /etc/qubes/policy.d/80-whonix.policy:43
2026-12-15T06:07:20+00:00 dom0 qrexec-policy-daemon[2242]: qrexec: qubes.GetDate+: anon-whonix -> @default: allowed to dom0
2026-12-15T06:08:35+00:00 dom0 qrexec-policy-daemon[2242]: qrexec: qubes.OpenURL: anon-whonix -> personal: denied: denied by the user /etc/qubes/policy.d/90-default.policy:53
```

The dom0 desktop also shows repeated "Denied: sdwdate-gui.ConnectCheck" notifications, because `sdwdate-gui` in the qube loses its access to `sys-whonix`. The policy daemon logs about one such denial per second.

### Additional information

When I changed the template of a running Fedora qube to a Whonix one, it got both tags at once. dom0 had denied its `sdwdate-gui.ConnectCheck` request before. After the change, `sys-whonix` answered it. The Kicksecure add-on adds and removes `sdwdate-gui-client` the same way. I tested that with a Debian template marked `kicksecure=1`, not with a Kicksecure template.

In `qubesd`, the property code [stores the new template](https://github.com/QubesOS/qubes-core-admin/blob/fb2b66d8a11b8d11ded97decce978ce9b18c6f28/qubes/__init__.py#L267-L281) before it fires `property-set:template`. Extension handlers are [attached to `LocalVM`](https://github.com/QubesOS/qubes-core-admin/blob/fb2b66d8a11b8d11ded97decce978ce9b18c6f28/qubes/ext/__init__.py#L98), so they [run before](https://github.com/QubesOS/qubes-core-admin/blob/fb2b66d8a11b8d11ded97decce978ce9b18c6f28/qubes/events.py#L172-L176) the `AppVM` handler [pins the active template](https://github.com/QubesOS/qubes-core-admin/blob/fb2b66d8a11b8d11ded97decce978ce9b18c6f28/qubes/vm/appvm.py#L61-L76). So the [Whonix handler](https://github.com/QubesOS/qubes-core-admin-addon-whonix/blob/cc2b3689c8e0b1f7776dd377043887e4b9302dff/qubeswhonix/__init__.py#L277-L287) already reads the new template. R4.3 [refuses](https://github.com/QubesOS/qubes-core-admin/blob/d092db8bd99f77b08eefa6e63e39b3313c26db34/qubes/vm/appvm.py#L131-L139) a template change on a running qube. I didn't run R4.3.

@ben-grande, should `qubesd` pin the active template before the add-ons see the change, or should the add-ons react only once the active template changes?

Logs and a full-screen screenshot of the prompt: PROOF_URL

<details>
<summary>Commands and output of steps 1-8</summary>

The commands for `anon-whonix` ran through `qvm-run -p` from dom0 with input from `/dev/null`. The Cancel in step 7 was a mouse click on the prompt. The policy daemon lines at the end are filtered to the time and URL requests.

```
# steps 1-7 of the issue; in-qube commands run with qvm-run -p from dom0, stdin from /dev/null; 2026-12-15T06:06:28Z

[dom0]$ qvm-start anon-whonix
(exit status 0)

[dom0]$ qvm-tags anon-whonix list
anon-vm
audiovm-dom0
created-by-dom0
guivm-dom0
sdwdate-gui-client
(exit status 0)

[anon-whonix]$ qrexec-client-vm @default qubes.GetDate
Request refused
(exit status 126)

[anon-whonix]$ qvm-open-in-vm personal https://example.org
(exit status 126)

[dom0]$ qvm-prefs anon-whonix template fedora-44-xfce
(exit status 0)

[dom0]$ qvm-prefs anon-whonix active_template
whonix-workstation-18
(exit status 0)

[dom0]$ qvm-tags anon-whonix list
audiovm-dom0
created-by-dom0
guivm-dom0
(exit status 0)

[anon-whonix]$ qrexec-client-vm @default qubes.GetDate
2026-12-15T06:07:20+00:00
(exit status 0)

[anon-whonix]$ qvm-open-in-vm personal https://example.org
(still waiting after 15 s; dom0 shows 1 'Operation execution' prompt)
(exit status 126)

[dom0]$ qvm-prefs anon-whonix template whonix-workstation-18
(exit status 0)

[dom0]$ qvm-tags anon-whonix list
anon-vm
audiovm-dom0
created-by-dom0
guivm-dom0
sdwdate-gui-client
(exit status 0)

# dom0 policy daemon decisions for anon-whonix during the steps
2026-12-15T06:07:14+00:00 dom0 qrexec-policy-daemon[2242]: qrexec: qubes.GetDate: anon-whonix -> @default: denied: denied by policy /etc/qubes/policy.d/90-default.policy:34
2026-12-15T06:07:17+00:00 dom0 qrexec-policy-daemon[2242]: qrexec: qubes.OpenURL: anon-whonix -> personal: denied: denied by policy /etc/qubes/policy.d/80-whonix.policy:43
2026-12-15T06:07:20+00:00 dom0 qrexec-policy-daemon[2242]: qrexec: qubes.GetDate+: anon-whonix -> @default: allowed to dom0
2026-12-15T06:08:35+00:00 dom0 qrexec-policy-daemon[2242]: qrexec: qubes.OpenURL: anon-whonix -> personal: denied: denied by the user /etc/qubes/policy.d/90-default.policy:53

# cleanup (not part of the steps)
(exit status 0)
```

</details>

Models used: finding by Claude Fable 5.2 and Gemini 4 Carbon, verification by Claude Opus 5.5, GPT 6.3 Astra and Gemini 4 Neon, review by GPT 6.3 Astra, Gemini 4 Neon and Gemini 4 Carbon, text by Claude Opus 5.5.

Written with AI assistance.
