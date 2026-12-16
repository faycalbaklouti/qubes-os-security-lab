# QubesOS/qubes-manager#484: what the maintainer wrote (verbatim, from the GitHub snapshot of 2026-12-16T03:03Z)

marmarta, 2026-12-10T12:23:18Z: "why those changes?"

marmarta, 2026-12-10T12:31:23Z: "Ok, that makes more sense, and yeah, I think we forgot this when adding support for images. Still, please do write as a person, the AI-written stuff is hard to read... (I'm not sure if it counts as "written with AI assistance when it looks like a direct chatbot output", it's just AI-written...)
But also, please do not use ctypes there, definitely not a good idea. Not sure which makes for the cleanest and least over-engineered solution, but ctypes is not it."

Our answer of 2026-12-10T12:44:16Z said ctypes was dropped (head 4d4202a4 uses time.monotonic()). Nothing from a maintainer since.
