# Audit Summary — Chunk Q44-G-0097

- **Chunk:** `Q44-G-0097` (`tree r44`, class `G`, 541 lines)
- **Files:** `qubes-core-admin/qubes/events.py:1-315` (16 functions), `qubes-core-admin/qubes/features.py:1-226` (13 functions)
- **Model run:** `ai-gateway/gemini/gemini-4-neon` (reasoning level: `xhigh`)

## Function Verdict Counts (`LEDGER.tsv`)
- **Total functions:** 29
- **clean:** 25
- **lead:** 4 (`Emitter.remove_handler`, `Emitter._match_event_handlers`, `Emitter._get_handler_funcs`, `Emitter._get_event_funcs`)
- **unreachable:** 0
- **not-built:** 0

## Leads in `FINDINGS.md` (2 distinct leads)

### High confidence (2)
1. **LEAD Q44-G-0097-01** (`qubes-core-admin/qubes/events.py:178`): Unbounded `@functools.cache` on `Emitter._match_event_handlers` lets any unprivileged qube under default policy (`qubes.FeaturesRequest * @anyvm dom0 allow`) permanently exhaust dom0 `qubesd` memory (OOM) by rotating unique `supported-rpc.*` keys. Specific to `r44` (`r43` unaffected); distinct from `EXP-U7` and survives per-call key caps and VM deletion.
2. **LEAD Q44-G-0097-02** (`qubes-core-admin/qubes/events.py:129`): `Emitter.remove_handler` leaves empty sets in `self.__handlers__` and never invalidates the unbounded `@functools.cache` tables on `_match_event_handlers` and `_get_handler_funcs`, permanently pinning disconnected `QubesMgmtEventsDispatcher` / `QubesDaemonProtocol` / `QubesAdminAPI` objects from `admin.Events` sessions in dom0 `qubesd` memory until daemon exit. Specific to `r44` (`r43` unaffected).

### Medium confidence (0)
- None.

### Low confidence (0)
- None.

## Non-security Functional Notes
- `qubes-core-admin/qubes/features.py:55` (`Features.__delitem__`): omits `pre_event=True` on `domain-feature-pre-delete:<key>` and fires the pre-delete event before `super().__delitem__(key)` verifies membership (`KeyError`). No default handler subscribes to `domain-feature-pre-delete:*` in `r44` and `admin.vm.feature.Remove` is denied to `@anyvm` by default.
- `qubes-core-admin/qubes/features.py`: inherits from `dict` without overriding Python 3.9+ `__ior__` (`|=`), though no `|=` usage on `.features` exists in `r44`.
- Validation mismatch between QubesDB path characters (`[a-zA-Z0-9_/.:@-]`) accepted by `qubes.FeaturesRequest` -> `supported_rpc` and `QubesAdminAPI._validate_feature_name` (`\A[a-zA-Z0-9_.+-]+\Z`) on `admin.vm.feature.Remove`; no path or command sink uses `supported-rpc.*` suffixes in `r44`.
