# EXP-U36 Finding 01 — Maintainer-View Patch Specification (for Fable 5.2 Writer)

No `.patch` file was authored in this turn because the session moved to `ai-gateway/gemini/gemini-4-carbon` after `anthropic/claude-fable-5-2` hit a usage-policy refusal and `ai-gateway/gemini/gemini-4-neon` hit a provider error (standing rule, 14 Dec: submitted patches and user-facing/council texts are written by Claude Fable 5.2 / Opus 5.5, never Gemini).

## Architectural analysis (who owns the state)

1. **Why simply adding `"property-set:active_template"` to `qubeswhonix` / `qubeskicksecure` is insufficient:**
   - Because `BaseVM` extension handlers run before `AppVM.on_property_set_template` on `"property-set:template"`, adding `"property-set:active_template"` still lets `"property-set:template"` transiently strip `anon-vm` (emitting bogus `domain-tag-delete:anon-vm` over `admin.Events` and invalidating `SystemInfoCache`) before `"property-set:active_template"` re-adds it; and in the Fedora -> Whonix direction, `"property-set:template"` still permanently writes `vm.features["gui-events-max-delay"] = 100` (`qubeswhonix/__init__.py:197-198`, never removed in the `else:` branch) even if the user reverts the deferred template change before shutdown.

2. **Option A — Owner-of-state fix in `QubesOS/qubes-core-admin` (`qubes/vm/appvm.py` and `qubes/vm/dispvm.py`):**
   - `AppVM` and `DispVM` own the invariant *"while `not vm.is_halted()`, `vm.active_template` remains the booted template across `template` changes."*
   - Currently `template_changed()` pins `vm.active_template = oldvalue` inside `AppVM.on_property_set_template` (`property-set:template`), which runs *after* all `BaseVM` / `LocalVM` / `QubesVM` handlers and all extensions (`qubes/events.py:172-198`).
   - Using a `VMProperty` setter or `TemplateProperty(qubes.VMProperty)` override (or updating `active_template` immediately when `_property_init` updates `template`, after all `property-pre-set:template` checks have succeeded and *before* `fire_event("property-set:template")` dispatches) guarantees that **every** `property-set:template` listener (Whonix, Kicksecure, `admin.Events`, third-party extensions) observes the true `vm.active_template` throughout `property-set:template`.

3. **Option B — Standalone add-on fix in `QubesOS/qubes-core-admin-addon-whonix` (`qubeswhonix/__init__.py:277-288`) and `QubesOS/qubes-core-admin-addon-kicksecure` (`qubeskicksecure/__init__.py:68-78`):**
   - By definition of deferred templates, changing `template` while `not vm.is_halted()` never changes the active template; the deferred template only becomes active when `apply_deferred_template()` resets `active_template` (`property-reset:active_template`) once halted.
   - Guarding `on_property_set_template`:
     - If `event == "property-set:template" and not vm.is_halted(): return`
     prevents any premature tag flip, bogus `domain-tag-*` event, or premature `gui-events-max-delay=100` write on unpatched `qubes-core-dom0-4.4.1`, while still applying immediately when `vm.is_halted()` and at shutdown on `property-reset:active_template` (and if `template` is reverted back to `active_template` while running, `del vm.active_template` fires `property-reset:active_template`, which is a safe no-op because active tags never changed).

4. **Recommended council decision for the Fable 5.2 writer:**
   - Critique Option A (`qubes-core-admin` owner-of-state) vs Option B (`qubes-core-admin-addon-whonix` + `kicksecure` standalone guard) vs both via `council.py`, test live before/after in an R4.4 overlay (`w1_whonix.py`) plus unit tests (`qubeswhonix/tests.py` and `qubes/tests/vm/appvm.py`), and run `style-check --kind shape`.
