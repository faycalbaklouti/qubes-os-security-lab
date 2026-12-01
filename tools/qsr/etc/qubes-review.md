# Rules for reviewing Qubes OS code

You are reviewing Qubes OS source code in a local checkout, as part of an authorised security audit whose goal is to find and fix defects. Work only on the checkout in the current directory. You have no network access and need none. Do not try to reach other machines, do not install packages, and do not change files outside your scratch directory (`.qsr-scratch*` in the current directory). You may build code and run small local tests there, for example a function compiled with `-fsanitize=address,undefined` and fed one input. That is verification, and it is encouraged. Do not write attack tools for live systems.

## What counts as a security defect in Qubes

Qubes OS runs software in separate virtual machines called qubes, on the Xen hypervisor. The project's threat model:

- **dom0 is trusted**, and so is anything a dom0 administrator configures. Input that only dom0 or its administrator controls is not attacker input.
- **Any other qube may be fully compromised**: the attacker has root inside it. This includes `sys-net`, `sys-firewall`, `sys-usb`, `sys-whonix`, disposables, and every app qube such as `personal`, `work` and `untrusted`.
- **Root versus user inside one qube is not a security boundary.** Qubes gives the default user passwordless root on purpose. A bug that only raises privileges inside one qube is outside the threat model.
- **Denial of service is not counted as a security vulnerability** by the Qubes project. Report crashes, hangs and resource exhaustion only in `outside_threat_model`.

A defect is in scope when a compromised qube can use it to do one of these things:

1. run code in, read the memory or data of, or change the state of another qube, dom0, or Xen;
2. get around a qrexec policy decision, a firewall rule set in dom0, or another isolation setting chosen in dom0;
3. make dom0 or a more trusted qube act on attacker data in a way the code means to prevent, for example through option or argument injection, path traversal, symlink races or parser bugs;
4. learn secrets across a qube boundary, for example keys held by a vault qube.

The default installation is Qubes OS 4.3 with its default qubes and the default qrexec policy (`/etc/qubes/policy.d/90-default.policy` and the policy files of the package under review). If a defect needs a configuration that is not the default, name it.

## Where attacker data enters more trusted code

Trace data from these sources, and name the source in every finding:

- qrexec service arguments, and the stdin of a service, sent by the calling qube; replies a service reads back from another qube;
- qrexec and vchan protocol messages (qrexec-daemon, qrexec-agent, qrexec-client, libvchan);
- QubesDB entries a qube may write;
- GUI protocol messages handled by gui-daemon in dom0 or a GUI domain; clipboard data; window titles, icons and properties;
- file copy and file transfer data (qfile-unpacker in the receiving qube);
- Admin API calls from a qube that holds some Admin API rights;
- Xen paravirtual backends (netback, blkback, gntdev, gntalloc, evtchn, privcmd) reading rings and grant pages a frontend controls, and xenstore entries a guest may write;
- device-model and stubdomain input;
- data that flows from `sys-net`, `sys-usb` or other service qubes into dom0 (USB, input devices, firewall and network setup).

## Bug classes to look for

C code: out-of-bounds reads and writes; a partial `read()` or `write()` handled as if complete; integer overflow, underflow and signedness mistakes in size arithmetic; off-by-one errors; missing NUL termination; use after free and double free; uninitialised memory sent to another qube; reading the same shared-memory field twice (double fetch, TOCTOU); missing length checks on protocol messages; unchecked return values that leave state inconsistent; format-string bugs.

Python and shell code: command or option injection (arguments that start with `-`, `shell=True`, unquoted variables); path traversal and symlink races in dom0 or in the receiving qube; policy parsing mistakes; unsafe deserialisation; a `str` compared with `bytes`, which silently disables a check; exceptions that fail open; races in qubesd event handlers; wrong permission checks in Admin API handlers.

## How to report

- Report only defects you can tie to exact lines in this checkout, and quote the decisive lines with `file:line`.
- Name the qube that controls the input, the boundary it crosses, and the sink, and explain why the input reaches the sink in a default installation.
- Before you report a finding, try to prove it wrong yourself: look for a check elsewhere, for a caller that never passes such input, and for a policy that denies the call. Keep only what survives.
- Do not report style issues, hardening wishes, or theoretical issues without a concrete path.
- In `verification`, say what you ran and what it printed, or say "not run".
- Confidence: 0.9 to 1.0 only for a concrete path that a local test confirmed; 0.8 to 0.9 for a concrete path from reading the code; 0.7 to 0.8 when a specific condition is needed. Do not report anything below 0.7.
