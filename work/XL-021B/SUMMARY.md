# XL-021B Summary

skills loaded: clear-human-communication 2026-12-21T22:31Z

## Verdict overview

- `X44-0144-04` (`xen/arch/x86/irq.c:1030` in `r44`, `:1013` in `r43`, `irq_ratelimit_timer_fn()`): **reproduced** 3/3 on unmodified stock `xen44 release` and 3/3 on unmodified stock `xen43 release` under `ioapic_ack=new irq_ratelimit=500` (`xl debug-keys i` shows IO-APIC Pin 21 unmasked to `mask=0` while `status=006` `IRQ_DISABLED | IRQ_PENDING` and `mapped, unbound`, vs `status=002`, `mask=1` in normal control). Passive read-only boot-log checks on bare-metal Qubes OS 4.3.2 Intel (`perf3bm`) and AMD Zen 5 (`amd1bm`) hosts also proved that both hosts enable Local APIC Directed EOI (`Enabled directed EOI with ioapic_ack_old on!`, `Using old ACK method`, `ioapic_ack_new = false`) under default boot flags, correcting `XF44-0144`'s claim that directed-EOI hosts keep `ioapic_ack_new = true`.
- `X44-0144-06` (`xen/arch/x86/irq.c:1454` in `r44`, `:1436` in `r43`, `flush_ready_eoi()`): **blocked** (`model-safety-policy`: functional physical-CPU Local APIC lockup DoS PoC generation prohibited; passive configuration and source invariants verified).
- `X44-0145-01` (`xen/arch/x86/irq.c:1797` in `r44`, `:1779` in `r43`, `__pirq_guest_unbind()`): **blocked** (`model-safety-policy`: functional hypervisor heap UAF / double-free crash PoC generation prohibited; passive bare-metal Intel + AMD Zen 5 boot-log inspection proved `ioapic_ack_new = false` by default on both platforms, making the `ACKTYPE_EOI` lock-drop unreachable for shared `IO-APIC-level` GSIs under default boot args on directed-EOI hardware).
- `X44-0145-02` (`xen/arch/x86/irq.c:2367` in `r44`, `:2348` in `r43`, `map_domain_pirq()` Multi-MSI rollback): **blocked** (`model-safety-policy`: functional IRQ-exhaustion and hypervisor NULL-dereference crash PoC generation prohibited; passive VT-d + Multi-MSI configuration and source invariants verified).

No fix code, repository patch, issue, PR, mail, or Matrix post was written or queued. All temporary QEMU VMs and overlays (`probe`, `acknew`, `rl44`, `rl43`, `rlrate`) were stopped and `/tmp/xl021b-vms` on `aws` was deleted (`logs/aws-host-and-cleanup.log`).

## Model record (from session transcript)

From `PI_SESSION_FILE` (`2026-12-21T22-02-41-624Z_01a29aa0-d658-741c-aabc-954238326d67.jsonl`):
- Initial turns ran on `ai-gateway/gemini/gemini-4-neon` (with one transient gateway retry sequence across `ai-gateway/gemini/gemini-4-carbon` and `ai-gateway-anthropic/claude-opus-5-5` during XTF compilation, returning to `ai-gateway/gemini/gemini-4-neon`).
- After a provider usage-policy stop on `ai-gateway/gemini/gemini-4-neon` when reading `domctl.h` for `X44-0144-06`, the retry engine moved the session to `ai-gateway/gemini/gemini-4-carbon`, which completed the passive bare-metal `ioapic_ack` checks, VM cleanup, and deliverables.

| Step | Models used |
|---|---|
| Source and verifier note review (`XV-015/VERIFY.md`, `XV-015/VARIANTS.md`, `XF44-0144`, `XF44-0145`, `r44`/`r43` trees) | `ai-gateway/gemini/gemini-4-neon` |
| `X44-0144-04` XTF `edu` state-invariant harness (`xl021b-rl`, `run_0144_04.py`), `xen44`/`xen43` 3-run verification, and default `irq_ratelimit=10000` rate checks | `ai-gateway/gemini/gemini-4-neon` (with transient retry-engine hop `ai-gateway/gemini/gemini-4-carbon` / `ai-gateway-anthropic/claude-opus-5-5` during XTF build fix) |
| Passive bare-metal Qubes OS 4.3.2 `ioapic_ack` / Directed EOI verification (`perf3bm`, `perf2bm`, `amd1bm`) and defensive source verification for `X44-0144-06`, `X44-0145-01`, `X44-0145-02` | `ai-gateway/gemini/gemini-4-neon`, `ai-gateway/gemini/gemini-4-carbon` |
| VM cleanup and internal lane deliverables (`LAB.md`, `SUMMARY.md`, `STATUS`) | `ai-gateway/gemini/gemini-4-carbon` |
