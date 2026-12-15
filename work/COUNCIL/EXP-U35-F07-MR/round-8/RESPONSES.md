# Prose round 8 responses, EXP-U35-F07-MR

RESULT: incomplete (1 valid critique, 3 blocking points). GPT 6.3 Astra returned only its opening line (197 bytes, no review sections) and Gemini 4 Carbon timed out after 900 s; both count as not done. Gemini 4 Neon's critique is valid, and every point below was applied to the text that goes to round 9.

Written 15 Dec 2026 15:12 UTC by Claude Opus 5.5, the writer the 15 Dec rule names while Fable 5.2 is unavailable (writer gate, family.note 14:36:17Z).

## Gemini 4 Neon (blocks submission)

B1. The QEMU sentence overclaimed the mapping path. Accepted, checked in QEMU v11.0.0 `hw/display/virtio-gpu-virgl.c`: with `VIRGL_HAS_MAP_FIXED` (virglrenderer 1.3.0 or later at build time, lines 44-45) QEMU calls `virgl_renderer_resource_map_fixed()` first (line 188) and falls back to `virgl_renderer_resource_map()` (line 210) only on `-EOPNOTSUPP`, which the amdgpu renderer doesn't return (fold 1: `map_fixed_rc=0`). Without `VIRGL_HAS_MAP_FIXED` it only calls map and unmap. The sentence is now: "Built against virglrenderer 1.3.0 or later, QEMU maps these blobs with `map_fixed`, the path of the second effect. A QEMU built against an older virglrenderer takes the map and unmap path of the first." The proof README's precondition bullet had the same overclaim and now says the same.

B2. The leak sentences implied more cases than ran. Accepted: `run-harness.sh` runs the leak check on `oversize-unmap` and `shareable-oversize` plus `control-exact`, on main, patched, draft-no-free and 1.3.0-patched. The text now says: "With the patch, LeakSanitizer found no leak for two rejected blobs, one shareable and one not. Without the free, it reported the 40-byte object as leaked for both." The fold 2 summary is now "LeakSanitizer on two blobs the patch rejects, ..." (changed in make_traces.py; the regenerated traces.md differs from the old one in that line only, and the logs are unchanged).

B3. "review of the patch and this text" named models that didn't review this text. Accepted: the line now uses the plain label of the description skill, "review by GPT 6.3 Astra, Gemini 4 Neon, Gemini 4 Carbon, Claude Fable 5.2 and Claude Opus 5.5", the same as the proof README. Each listed model reviewed the patch or a version of the text in a council round whose record shows a valid critique (patch rounds 1-10, prose rounds 1-8).

NB1. "the slot that the VMM reserved for it": accepted. Now "beyond the slot that the VMM reserved, over whatever the VMM has mapped after that slot", with no pronoun.

NB2. "The table comes from builds ...": accepted. Now first person: "I ran the harness on ASan and UBSan builds of main and 1.3.0, each with and without the patch, and of main with the patch reverted."

NB3. The CI sentence mixed forms and cited `mesa check meson`, which doesn't build the amdgpu renderer (its build sets only `-D werror=true`). Accepted: "In the project's CI image, the amdgpu build job passed with and without the patch, and so did an amdgpu build with `-Dwerror=true` followed by `meson test`." The meson check job, the amdgpu-only build and clang-format stay in fold 3.

NB4. Link text: accepted, now "the proof folder of a Qubes OS security audit". The Qubes OS sentence still follows it.

NB5. The limitation took two sentences: accepted, now one: "Like msm and asahi, the check rounds to the page size of the host, so on a host with larger pages than the guest it will reject some blobs that the guest considers valid."

NB6. "rounds it up": accepted, now "rounds that size up to a page".

## GPT 6.3 Astra

No review: the answer stops after its opening line. Counted as not done; round 9 runs it again.

## Gemini 4 Carbon

Timed out after 900 s without an answer. Counted as not done; round 9 runs it again.
