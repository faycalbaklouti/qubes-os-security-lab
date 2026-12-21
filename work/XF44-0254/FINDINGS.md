# Findings — X44-0254 (`r44`)

## LEAD X44-0254-01 | tools/xenstored/hashtable.c:89 | Unkeyed deterministic hash() over DJB2 lets an unprivileged guest force O(N) lookup chains in single-threaded xenstored

### Path from attacker to line
- Entry point: Any unprivileged guest (HVM/PVH qube, PV stubdom, or driver domain) writing XenStore requests (`XS_WRITE`, `XS_READ`, `XS_DIRECTORY`, `XS_RM`, `XS_TRANSACTION_START`/`XS_TRANSACTION_END`) to its shared XenStore ring and signalling its event channel.
- Read path (unthrottled by WRL):
  1. `tools/xenstored/core.c:2867-2868` (`main` -> `handle_input`)
  2. `tools/xenstored/core.c:2230` (`handle_input` -> `consider_message`)
  3. `tools/xenstored/core.c:2156` (`consider_message` -> `process_message`)
  4. `tools/xenstored/core.c:2102` (`process_message` -> `wire_funcs[XS_READ].func` = `do_read`)
  5. `tools/xenstored/core.c:1395` (`do_read` -> `get_node_const`)
  6. `tools/xenstored/core.c:1315` (`get_node_const` -> `read_node_const`)
  7. `tools/xenstored/core.c:786` (`read_node_const` -> `read_node_alloc`)
  8. `tools/xenstored/core.c:709` (`read_node_alloc` -> `db_fetch`)
  9. `tools/xenstored/core.c:546` (`db_fetch` -> `hashtable_search(nodes, db_name)`)
  10. `tools/xenstored/hashtable.c:203` (`hashtable_search` -> `hashtable_search_entry`)
  11. `tools/xenstored/hashtable.c:150` (`hashtable_search_entry` -> `hash(h, k)`)
- Write / node-creation path:
  1. `core.c:2102` (`process_message` -> `do_write`) -> `core.c:854` (`write_node_raw` -> `db_write`)
  2. `core.c:634` (`db_write` -> `hashtable_add(nodes, name, data)`)
  3. `hashtable.c:169,186` (`hashtable_add` -> `hashtable_search_entry` -> `hash`, and `e->h = hash(h, k)`)
- Transaction read-copy path (also inserts into global `nodes` hashtable):
  1. `core.c:712` / `read_node_helper` -> `tools/xenstored/transaction.c:285-290` (`access_node` on `NODE_ACCESS_READ` -> `write_node_raw(conn, i->trans_name, node, NODE_CREATE, true)` with `no_quota_check = true`) -> `core.c:634` (`hashtable_add`) -> `hashtable.c:186` (`hash`)
- Recursive removal path:
  1. `core.c:2102` (`process_message` -> `do_rm`) -> `core.c:1790` (`rm_node`) -> `core.c:1507` (`db_delete`) -> `core.c:673` (`hashtable_remove`) -> `hashtable.c:237-238` (`hash`, called twice per removal)

### What the attacker controls and what goes wrong
The global XenStore database `nodes` is created in `tools/xenstored/core.c:2336`:

```c
nodes = create_hashtable(NULL, "nodes", hash_from_key_fn, keys_equal_fn,
                         HASHTABLE_FREE_KEY | HASHTABLE_FREE_VALUE);
```

`hash_from_key_fn` (`tools/xenstored/core.c:2312-2322`) computes unkeyed 32-bit DJB2 over the node path string:

```c
static unsigned int hash_from_key_fn(const void *k)
{
	const char *str = k;
	unsigned int hash = 5381;
	char c;

	while ((c = *str++))
		hash = ((hash << 5) + hash) + (unsigned int)c;

	return hash;
}
```

`tools/xenstored/hashtable.c:89-99` (`hash`) then applies a fixed, unkeyed bijective 32-bit bit-mixing function to the output of `h->hashfn(k)`:

```c
static unsigned int hash(const struct hashtable *h, const void *k)
{
    /* Aim to protect against poor hash functions by adding logic here
     * - logic taken from java 1.4 hashtable source */
    unsigned int i = h->hashfn(k);
    i += ~(i << 9);
    i ^=  ((i >> 14) | (i << 18)); /* >>> */
    i +=  (i << 4);
    i ^=  ((i >> 10) | (i << 22)); /* >>> */
    return i;
}
```

And `tools/xenstored/hashtable.c:144-162` (`hashtable_search_entry`) and `241-253` (`hashtable_remove`) walk the bucket chain comparing `hashvalue == e->h` before calling `h->eqfn(k, e->k)` (`strcmp`):

```c
    hashvalue = hash(h, k);
    index = indexFor(h->tablelength, hashvalue);
    ...
    for (e = h->table[index]; e; e = e->next)
    {
        /* Check hash value to short circuit heavier comparison */
        if ((hashvalue == e->h) && (h->eqfn(k, e->k)))
            return e;
    }
```

An unprivileged guest controls path names under `/local/domain/<domid>/` up to `XENSTORE_REL_PATH_MAX` (2048 bytes, `domain.c:107`), up to `ACC_NODES = 1000` permanent nodes (`domain.c:96`), `ACC_MEM = 2.5 MB` (`domain.c:100`), and up to `ACC_TRANS = 10` concurrent transactions each touching `ACC_TRANSNODES = 1024` transaction-local nodes (`domain.c:103-104`, `transaction.c:251,289-290`).

Because `hash_from_key_fn` is linear modulo 2^32 (`h' = 33 * h + c`) and `hash()` is a deterministic unkeyed function of that 32-bit output (no per-process random seed or keyed hash):
- **Consequence 1 (`shown`)**: Distinct valid XenStore path components differing by 2-byte equivalents with equal `33 * c0 + c1` (for example `"b0"` and `"aQ"`, where `33 * 98 + 48 == 33 * 97 + 81 == 3282`) yield identical 32-bit `hash_from_key_fn()` values for any prefix, including an unknown `trans->generation` prefix in `transaction_get_node_name()` (`transaction.c:192`). Consequently, `hash()` produces the exact same 32-bit `e->h` for all such paths.
- **Consequence 2 (`shown`)**: Because `e->h` is identical across all colliding entries, `indexFor(h->tablelength, e->h)` maps every colliding entry to the same bucket regardless of `tablelength`; `hashtable_expand()` (`hashtable.c:101-142`) cannot split the chain when the table grows.
- **Consequence 3 (`shown`)**: In `hashtable_search_entry()` (`hashtable.c:157`) and `hashtable_remove()` (`hashtable.c:244`), the `hashvalue == e->h` short-circuit evaluates true for every colliding entry in the chain, forcing `strcmp(k, e->k)` against every entry. When colliding paths share a long common prefix (up to ~2000 bytes), each `strcmp()` scans the shared prefix before differing.
- **Consequence 4 (`shown`)**: Because `33` is odd (invertible mod 2^32), any target 32-bit DJB2 hash (such as `"/"` or `"/local/domain"`) can be matched under a guest's `/local/domain/<domid>/` prefix, placing the guest's colliding chain into the same bucket queried by dom0 and other domains.
- **Consequence 5 (`inferred`)**: In the single-threaded dom0 `xenstored` event loop, repeated unthrottled `XS_READ` requests (`wrl_apply_debit_direct` in `transaction.c:234-238` only debits writes, not reads) or a single recursive `XS_RM` over a directory of ~1,000 colliding long-prefix nodes (~1,000 * 500 `strcmp` calls of ~1,900 bytes, plus duplicate `hash()` calls in `hashtable_remove` line 237-238) or transaction reads/aborts across 10 transactions can consume sustained single-threaded CPU in `xenstored` and add latency for dom0 toolstack and other qubes. Actual wall-clock stall duration on Qubes hardware was not measured here and requires a lab test.

### Preconditions under Qubes defaults
- Domain type: Any unprivileged HVM or PVH qube, PV stub domain, or driver domain (`sys-net`, `sys-usb`).
- XenStore daemon: C `xenstored` in dom0. Verified in `qubes-vmm-xen/xen.spec.in` lines 3-4, 408, 710 (`%define with_ocaml 0`, `%define build_ocaml 0`, `OCAML_TOOLS=n`, `systemctl enable xenstored.service`).
- Quotas: Default `quotas[ACC_N]` in `tools/xenstored/domain.c:95-110` (`ACC_NODES = 1000`, `ACC_MEM = 2.5 MiB`, `ACC_TRANS = 10`, `ACC_TRANSNODES = 1024`, `ACC_PATHLEN = XENSTORE_REL_PATH_MAX = 2048`, `ACC_NODESZ = 2048`). Verified `qubes-vmm-xen` and `qubes-core-admin` do not override these quotas.
- XSM: Off by default on Qubes OS; does not affect userspace `xenstored` hashing.
- Could not establish from source alone: exact millisecond latency impact on concurrent dom0 `xenstore-read` / `libxl` operations on Qubes bare-metal hardware under default `ACC_NODES=1000` and `ACC_MEM=2.5 MiB` (and whether multiple cooperating qubes or transaction read-copies amplify stall duration into visible toolstack timeouts).

### Decisive observation for a lab test
Compare single-threaded dom0 `xenstored` CPU time and concurrent dom0 `xenstore-read` latency in two runs from a single unprivileged qube under default Qubes quotas:
1. Baseline: populate ~950 long-prefix nodes (~1,900-byte paths) with distinct random suffixes under `/local/domain/<domid>/` and measure time for (a) a burst of `XS_READ` queries for a missing long-prefix path and (b) a single recursive `XS_RM` of the parent directory.
2. Colliding set: populate the same count and path length using suffixes with identical 32-bit DJB2 hashes (and optionally matching the hash of `"/"`), and repeat (a) and (b).
The decisive signal is a large (order-of-magnitude / ~100x-1000x) jump in `xenstored` CPU time per lookup and per recursive `XS_RM`, along with increased dom0 `xenstore-read` latency during the colliding run, while confirming with a patched keyed hash (e.g., per-process random SipHash key) that the jump disappears.

### Duplicate search
- Newest upstream `xen.git` (`/srv/qubes-lab/repos/xen`, HEAD `119f9b8f47`): `git log -L 89,99:tools/xenstored/hashtable.c` shows `hash()` is unchanged since its introduction in `186f0e02a1c6` (2006), with only constification (`5b46dd85d051`, 2023) and style cleanup (`d3c7262d7535`, 2023). Not fixed upstream.
- `xsa-history.tsv`: `tools/xenstored/hashtable.c` has no prior XSAs (`-`).
- Public tracker (`/srv/qubes-lab/tracker`): grepped for `hashtable`, `hash_from_key_fn`, `hashtable_iterate`, `domain_memory_add`, and `xenstored` across `advisories/`, `docs/submissions.md`, and `work/`. Prior tracker xenstored items cover `send_event` `out_list` stall (advisory 60 / `FACTS-23.md`), transaction missing-node read memory accounting (`FACTS-24.md`), soft-reset `domain.c` UAF (advisory 26), and live-update hygiene (advisory 65). None report unkeyed hashing or hash-collision chains in `hashtable.c` / `hash_from_key_fn`.

### Comparison with `r43`
- `diff -u trees/r43/tools/xenstored/hashtable.c trees/r44/tools/xenstored/hashtable.c` is empty (0 lines changed). `r43` (Xen 4.19.6 / Qubes OS 4.3) has the exact same code in `hashtable.c` and the same DJB2 `hash_from_key_fn` in `core.c`.

### Variants
Ran `xenidx.py similar r44:tools/xenstored/hashtable.c:hash -k 15` and `xenidx.py query --tree r44 "unkeyed hash function computing bucket index from guest controlled string or key" -k 15`. Checked hits:
- `tools/xenstored/core.c:hash_from_key_fn` (2312-2322): direct partner/root cause feeding unkeyed DJB2 into `hashtable.c:hash()` for `nodes` and `checkstore` hashtables; also computes `(unsigned int)c` on signed `char c` (harmless for ASCII xenstore paths). Same defect pair.
- `tools/xenstored/domain.c:domhash_fn` (1685-1688): hashes `domid_t` assigned by dom0/Xen into `domhash`; guests cannot control `domid` or create thousands of domains, so not guest-exploitable.
- `tools/xenstored/hashtable.c:indexFor`, `hashtable_search_entry`, `hashtable_add`, `hashtable_remove`: callers/callees in this same hashtable implementation.
- `xen/crypto/vmac.c:l3hash`, `vhash`: cryptographic keyed MAC (uses per-context secret key material), not an unkeyed hashtable hash.
- `xen/lib/xxhash64.c:xxh64`, `xxh64_digest`: generic 64-bit hash library helper taking an explicit `uint64_t seed`.
- `xen/common/numa.c:compute_hash_shift`: `__init` boot-time NUMA physical address mapping only, not guest-reachable.

### Optional features, modes, and parameters
- **C `xenstored` vs OCaml `oxenstored`**: Qubes default is C `xenstored` (`%define with_ocaml 0`, `%define build_ocaml 0`, `OCAML_TOOLS=n` in `qubes-vmm-xen/xen.spec.in`; `XENSTORETYPE=daemon` in `tools/hotplug/Linux/launch-xenstore.in`). Guest cannot change it.
- **Per-domain quotas (`ACC_NODES=1000`, `ACC_MEM=2.5 MiB`, `ACC_TRANS=10`, `ACC_TRANSNODES=1024`, `ACC_PATHLEN=2048`)**: Compiled-in defaults in `tools/xenstored/domain.c:95-110`; no override in `launch-xenstore.in`, `xenstored.service.in`, `qubes-vmm-xen`, or `qubes-core-admin`. Guest cannot change them.
- **Write Rate Limiting (WRL)**: Enabled by default in C `xenstored` (`domain.c:188-192`), applies only to writes (`transaction.c:234-238`), not reads (`XS_READ`/`XS_DIRECTORY`). Guest cannot change it.

### Ratings
- `defect: medium` — `hashtable.c:89-99` uses an unkeyed deterministic mixer over unkeyed 32-bit DJB2 (`core.c:2312`) for attacker-controlled XenStore path keys in the single-threaded dom0 `xenstored` daemon, completely defeating hash bucket dispersion and the `hashvalue == e->h` fast reject. Rated medium (not high) because the impact is availability/CPU degradation in dom0 `xenstored`, not memory corruption or cross-domain disclosure, and per-domain quotas bound a single guest's permanent node count to 1,000.
- `trigger under Qubes defaults: high` — Every unprivileged qube, stubdom, and driver domain on default Qubes OS 4.3 and 4.4 communicates with C `xenstored`, can freely write ~1,000 colliding paths under `/local/domain/<domid>/` (plus transaction entries), and can issue unthrottled `XS_READ` and recursive `XS_RM` requests with zero special configuration.
