# Responses, RESUBMIT-V3-Gizooyx-qubes-os-helper-2-code-v4 round 1 (shape, tree cf56cba5ea1b05585bf85f11b8e9682cb06c2303)

Author: Claude Opus 5.5 (anthropic/claude-opus-5-5). Critic: GPT 6.3 Astra, verdict ship, 0 blocking points.

- Scope: agreed, no change.
- Ownership: agreed. The type check and the name selection stay in build_safe_remote_tar_extract_script(), the name filter stays in detect_formulas(), and the tab only chooses untrusted=True. No change.
- Reuse: agreed. The new FORMULA_NAME_RE is needed because neither existing pattern requires an alphanumeric first character, which is what drops _grains and _modules. No change.
- Tests: agreed. Each test has its own partial-revert arm in arms.out. The formula test also fails on base because the old signature has no untrusted argument, but the partial revert "formula-names" (if False:) shows it fails on the filter itself. No change.
- Compatibility: agreed and already stated in FACTS.md (folders with hard links are refused, dotted or punctuated names from a qube are hidden). No change.

No code change after this round, so tree cf56cba5 is the tree that ships.
