# QubesOS/qubes-builderv2#274

executors: unpack copy-out into a temporary directory [sec:mid]

Decision: left as is.

First two paragraphs name the attacker (a compromised disposable used for one component), the boundary (writing into other components during copy-out) and what the live 4.3.2 run showed (a planted git hook ran in another component's fetch disposable after its signed tag was verified and changed its fetched source).
