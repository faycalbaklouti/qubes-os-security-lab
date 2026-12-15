# Results so far: the shipped packages (lab run of 15 Dec 2026, in progress)

Private Qubes OS 4.3.2 lab (dom0 qubes-core-dom0-4.3.53-1.fc41, Xen 4.19.6, dom0 KSM off), templates fedora-44-xfce (SELinux enforcing, selinux-policy-targeted-44.13-1.fc44) and debian-13-xfce. The dom0 test package is built from the branch (10 tests), so the two new tests run against each template package.

## Test runner: `QUBES_TEST_TEMPLATES=<t> python3 -m qubes.tests.run -v splitssh.tests/TC_00_Direct_<t>`, qubesd stopped

| template, package | existing 8 tests | test_080 | test_090 |
|---|---|---|---|
| Fedora 44, shipped qubes-split-ssh-1.1.0-1.fc44 | pass | FAIL: "the agent signed without confirmation" | FAIL: "reload ignored the file: install -m 000 /dev/null" |
| Debian 13, shipped 1.1.0-1+deb13u1 | pass | pass | FAIL: "reload ignored the file: install -m 000 /dev/null" |

## Scenario on the shipped package (five keys: -c, -t 60, -h github.com, a linked option file with -c, none)

- Fedora 44: after a vault boot the journal has 5 AVC denials `{ read }` for `comm="start-agent"`, `scontext=system_u:system_r:init_t:s0`, `tcontext=...ssh_home_t`, one per option file (`tclass=lnk_file` for the linked one). The client signed with all five keys.
- Fedora 44, `split-ssh reload work` with the `-c` key's option file at mode 000: exit 0, the key was loaded without `-c`, and the client signed with it. With the file readable again, `split-ssh add work` applied every option.
- Fedora 44, service restarted with that option file as a dangling link: the service stayed up (0 restarts) and the client signed with every key.
- Debian 13: `-c`, `-h` and the linked `-c` were applied (the agent refused those signatures). The `-t 60` key still signed at the 70 s check; the container check below shows that `start-agent` applies lifetimes, so the 70 s check came too early (the service adds keys one `runuser` call at a time during boot). The check now runs at 130 s, and the stock scenarios run again at the end.

Container check of `main`'s `start-agent` (Debian 13, openssh-client 1:10.0p1-7+deb13u4): with `-t 15` in the option file, the key was listed at 3 s and gone at 20 s.

## The plain `-e` experiment build (commit f94ef58 on fd31f51, never submitted)

| template | test_080 | test_090 |
|---|---|---|
| Fedora 44 | pass | FAIL at the dangling link: "reload ignored the file: ln -sf /nonexistent" (the mode-000 case passed) |
| Debian 13 | pass | FAIL at the dangling link, the same message |

Fedora scenario on that build: `-c` and `-h` refused, the `-t 60` key gone at the 131 s check, but the key whose option file is a link signed for the client, with 2 AVC denials `{ read }` on `id_link.ssh-add-option`, `tclass=lnk_file`. Service timeline: started at 13:30:27.8, the runuser sessions of the agent and the ssh-add calls opened between 13:30:30.9 and 13:30:35.7.

## Still running

The built package (all 10 tests on both templates, the scenario with the error steps), and the shipped package again (test_080 and test_090).
