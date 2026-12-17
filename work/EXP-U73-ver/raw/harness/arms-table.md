| Arm | Clock at bootstrap | Build-timeout learning | After the forward step | NEWNYM | ACTIVE | One SOCKS stream |
|---|---|---|---|---|---|---|
| A12h | -12 h | on (fresh state) | circuit-established=1, dormant=1 at +2s, circuit-established=1, dormant=1 at +297s | circuit-established=1, dormant=1 | circuit-established=1, dormant=1 | rc=0, then circuit-established=1, dormant=0 |
| A2h | -2 h | on (fresh state) | circuit-established=1, dormant=1 at +2s, circuit-established=1, dormant=1 at +297s | circuit-established=1, dormant=1 | circuit-established=1, dormant=1 | rc=0, then circuit-established=1, dormant=0 |
| C10m | -10 min (control) | on (fresh state) | circuit-established=1, dormant=0 at +2s, circuit-established=1, dormant=0 at +297s | circuit-established=1, dormant=0 | circuit-established=1, dormant=0 | rc=0, then circuit-established=1, dormant=0 |
| B12h | -12 h | off (converged gateway) | circuit-established=0, dormant=1 for 417 s | circuit-established=0, dormant=1 | circuit-established=0, dormant=1 | rc=35, then circuit-established=1, dormant=0 |
| B2h | -2 h | off (converged gateway) | circuit-established=1, dormant=1 at +2s, circuit-established=1, dormant=1 at +417s | circuit-established=1, dormant=1 | circuit-established=1, dormant=1 | rc=0, then circuit-established=1, dormant=0 |
| D10m | -10 min (control) | off (converged gateway) | circuit-established=0, dormant=0 at +2s, circuit-established=1, dormant=0 at +417s | circuit-established=1, dormant=0 | circuit-established=1, dormant=0 | rc=0, then circuit-established=1, dormant=0 |
