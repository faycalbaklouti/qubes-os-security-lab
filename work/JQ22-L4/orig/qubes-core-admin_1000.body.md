Fixes disposables created from a firewalled template losing their inherited firewall rules after a `qubesd` restart, reboot, or backup restore.

`DispVM.__init__()` clones `template.firewall` before the disposable's directory exists on disk, and nothing wrote `firewall.xml` once the directory was created.

### Change

- On `domain-create-on-disk`, save `self.firewall` when the template has a `firewall.xml` on disk (matching `AppVM` behavior and avoiding creating `firewall.xml` for default unfirewalled disposables).
- Disjoint from #999 so both PRs merge without conflict.

Fixes QubesOS/qubes-issues#11318

Written with AI assistance.
