import qubesadmin
app = qubesadmin.Qubes()
for name in ("vm-pool", "varlibqubes", "e2e-u2v-pool"):
    if name not in app.pools:
        continue
    pool = app.pools[name]
    print(f"{name}: config['ephemeral_volatile']={pool.config['ephemeral_volatile']!r}"
          f"  Pool.ephemeral_volatile={pool.ephemeral_volatile!r}")
