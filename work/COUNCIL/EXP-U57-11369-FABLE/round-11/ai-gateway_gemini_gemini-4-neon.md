BLOCKING: none

NON-BLOCKING:
- `comment.md` paragraph 5, `"In all 18 runs with lazy switching, the observing qube had PKRU state enabled in its XCR0."` (T2/T3 cohesion with the issue body): against `#11369`'s assumption that a `CR4.PKE=0` guest is required, this bare observation can read to someone who has not opened the linked README as a condition needed for the leak rather than evidence that the leak held despite PKRU being enabled. | Add a brief contrastive cue in that sentence indicating that the signal appeared even with PKRU state enabled in XCR0, matching how the README frames that fact.
- `reply.md` paragraph 2, `"The [Qubes OS documentation](https://doc.qubes-os.org/en/latest/user/security-in-qubes/data-leaks.html) says Qubes OS can't prevent all leaks between qubes. So I'd wall off CPU features that qubes share when they're risky for side channels, for the same reason Qubes OS keeps \`smt=off\` by default."` (W6/T3 connective): `"So"` presents walling off shared CPU features as a direct logical consequence of Qubes OS not being able to prevent all leaks, whereas the cited documentation states a limit of Qubes's firewall and software isolation rather than a premise implying CPU-feature restrictions. | Replace that consequence connective with a concessive transition, or state briefly that firewalling alone does not stop hardware side channels, so the link to walling off shared CPU features follows directly.

CHOICE: n/a

VERDICT: ready
