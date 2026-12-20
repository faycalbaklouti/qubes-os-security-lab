# REV-712-MARMAREK-SHAPE round 1 (shape, tree 04baea4776d2e7c7751889c87981f4621f7ad046): answers

Author of the code: Claude Opus 5.5 (this lane). Critic: GPT 6.3 Astra (another family). Result: clean, VERDICT ship, no blocking
point. Shortstat against the base 573c5c05: 1 file changed, 27 insertions, the same as before the round; the tree is unchanged.

- Smallest fix: agreed, no change.
- State ownership (`post_upgrade()` lines 396-429: discovery, fingerprint match, repair and report, mount release): agreed, no change.
- Existing helpers (searched pacman-key, pacman-conf, GPGDir, keygrip, private-keys-v1.d, mount helpers; none does the repair):
  agreed, no change.
- Removals and tests: nothing to delete, no committed test; container case 4 checks behaviour over two upgrades. No change.
- Behaviour beyond the bug: the two limits it names are stated on the proof page and in the PR text (a moved keyring without a ramfs
  gets its new master key on disk; after a repair of a moved keyring, the old default keyring still trusts the key). No change.
- Evidence: the container runs used tree-new2, whose code equals the final file; only the comment at lines 407-408 differs. The
  container cases run once more on the final file for the proof page.
