Fixes temporary `expire=` firewall rules remaining active in `sys-firewall` after `qubesd` restarts or when cloned into disposables.

Temporary rules rely on an in-memory `asyncio` timer in `qubesd` (QubesDB entries omit `expire=`). Because `Firewall.save()` was the only place scheduling expiration and `vm.firewall` is lazy-loaded, restarting `qubesd` dropped the timer and left expired allow rules enforced while `qvm-firewall` hid them.

### Change

- Have `_expire_rules()` drop expired rules from `self.rules` in a single pass and return `(expired, nearest_expire)`, used by both `save()` and the timer callback `_on_expire_timer()`.
- Schedule the nearest expiration timer in `Firewall.load()`, `Firewall.clone()`, and `Firewall.save()`, and cancel it on domain deletion, disk removal, or `close()`.
- Load `self.firewall` on `domain-load` in `NetVMMixin`, scheduling `call_later(0.0, self._on_expire_timer)` for already-expired rules so QubesDB resyncs after startup handlers finish.

Fixes QubesOS/qubes-issues#11319

Written with AI assistance.