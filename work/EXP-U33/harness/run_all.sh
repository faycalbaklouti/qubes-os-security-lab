#!/usr/bin/env bash
set -euo pipefail
mkdir -p /srv/lanes/EXP-U33/harness/out

cat > /srv/lanes/EXP-U33/harness/h1_xenvbd_sector_sg.c <<'EOF'
#include <stdio.h>
#include <stdint.h>
#include <stdlib.h>
#include <string.h>
#include <stdbool.h>

#define PAGE_SIZE 4096u
#define PAGE_SHIFT 12u
#define BLKIF_SECTOR_SHIFT 9u
#define BLKIF_SECTOR_SIZE 512u
#define SECTORS_PER_PAGE (PAGE_SIZE / BLKIF_SECTOR_SIZE)

typedef struct {
    uint64_t PhysicalAddress;
    uint32_t Length;
} STOR_SG_ELEM;

typedef struct {
    uint32_t NumberOfElements;
    STOR_SG_ELEM List[];
} STOR_SG_LIST;

typedef struct {
    uint64_t BlkifSectorCount;
    uint32_t SectorSize;
    uint32_t SectorShift;
    uint32_t PhysSectorSize;
} XENVBD_DISKINFO;

typedef struct {
    STOR_SG_LIST *SGList;
    uint32_t SGIndex;
    uint32_t SGOffset;
    uint32_t DataTransferLength;
    uint32_t CdbTransferBlocks;
} SRB_EXT;

static void FrontendReadDiskInfo(XENVBD_DISKINFO *d, uint32_t new_sector_size,
                                 uint32_t new_phys_size, uint64_t new_sectors,
                                 bool connected, bool fixed) {
    if (fixed) {
        if (new_sector_size < BLKIF_SECTOR_SIZE || new_sector_size > PAGE_SIZE ||
            (new_sector_size & (new_sector_size - 1)) != 0) {
            printf("FIXED: rejected invalid SectorSize %u\n", new_sector_size);
            return;
        }
        if (connected && d->SectorSize != 0 && new_sector_size != d->SectorSize) {
            printf("FIXED: rejected runtime SectorSize mutation %u -> %u on active disk\n",
                   d->SectorSize, new_sector_size);
            return;
        }
    }
    d->SectorSize = new_sector_size;
    d->PhysSectorSize = new_phys_size;
    d->BlkifSectorCount = new_sectors;
    if (d->SectorSize < BLKIF_SECTOR_SIZE || (d->SectorSize & (d->SectorSize - 1)) != 0)
        d->SectorSize = BLKIF_SECTOR_SIZE;
    d->SectorShift = (uint32_t)__builtin_ctz(d->SectorSize) - BLKIF_SECTOR_SHIFT;
    if (d->PhysSectorSize < d->SectorSize || d->PhysSectorSize % d->SectorSize != 0)
        d->PhysSectorSize = d->SectorSize;
}

static bool AdapterGetNextSGEntry(SRB_EXT *ext, uint32_t max_len, uint64_t *pfn,
                                  uint32_t *offset, uint32_t *length, bool fixed) {
    if (fixed && ext->SGIndex >= ext->SGList->NumberOfElements) {
        printf("FIXED: AdapterGetNextSGEntry stopped OOB at SGIndex=%u (NumElems=%u)\n",
               ext->SGIndex, ext->SGList->NumberOfElements);
        return false;
    }
    STOR_SG_ELEM *e = &ext->SGList->List[ext->SGIndex];
    uint64_t addr = e->PhysicalAddress + ext->SGOffset;
    *offset = (uint32_t)(addr & (PAGE_SIZE - 1));
    uint32_t rem = e->Length - ext->SGOffset;
    uint32_t page_rem = PAGE_SIZE - *offset;
    uint32_t n = rem < page_rem ? rem : page_rem;
    if (n > max_len) n = max_len;
    *length = n;
    *pfn = addr >> PAGE_SHIFT;
    ext->SGOffset += n;
    if (ext->SGOffset >= e->Length) {
        ext->SGIndex++;
        ext->SGOffset = 0;
    }
    return true;
}

static int BlkifRingPrepareReadWrite(XENVBD_DISKINFO *d, SRB_EXT *ext, bool fixed) {
    uint64_t sectors_left64 = (uint64_t)ext->CdbTransferBlocks << d->SectorShift;
    if (fixed && (sectors_left64 > UINT32_MAX || sectors_left64 * BLKIF_SECTOR_SIZE > ext->DataTransferLength)) {
        printf("FIXED: rejected SRB length mismatch (SectorsLeft*512=%llu > DataTransferLength=%u)\n",
               (unsigned long long)(sectors_left64 * BLKIF_SECTOR_SIZE), ext->DataTransferLength);
        return -1;
    }
    uint32_t sectors_left = (uint32_t)sectors_left64;
    int grants = 0;
    while (sectors_left > 0) {
        uint64_t pfn = 0;
        uint32_t off = 0, len = 0;
        if (!AdapterGetNextSGEntry(ext, sectors_left * BLKIF_SECTOR_SIZE, &pfn, &off, &len, fixed))
            return -1;
        uint32_t sectors_now = len / BLKIF_SECTOR_SIZE;
        if (sectors_now == 0) sectors_now = 1;
        printf("  segment %d: pfn=0x%llx off=%u len=%u (SGIndex now %u/%u)\n",
               grants, (unsigned long long)pfn, off, len, ext->SGIndex, ext->SGList->NumberOfElements);
        grants++;
        sectors_left = (sectors_left > sectors_now) ? (sectors_left - sectors_now) : 0;
    }
    return grants;
}

int main(int argc, char **argv) {
    bool fixed = (argc > 1 && strcmp(argv[1], "--fixed") == 0);
    XENVBD_DISKINFO disk = {0};
    FrontendReadDiskInfo(&disk, 512, 512, 131072, false, fixed);
    FrontendReadDiskInfo(&disk, 4096, 4096, 131072, true, fixed);
    STOR_SG_LIST *sg = calloc(1, sizeof(STOR_SG_LIST) + 1 * sizeof(STOR_SG_ELEM));
    sg->NumberOfElements = 1;
    sg->List[0].PhysicalAddress = 0x12345000ULL;
    sg->List[0].Length = 512;
    SRB_EXT ext = { .SGList = sg, .SGIndex = 0, .SGOffset = 0, .DataTransferLength = 512, .CdbTransferBlocks = 1 };
    int rc = BlkifRingPrepareReadWrite(&disk, &ext, fixed);
    printf("rc=%d SectorSize=%u SectorShift=%u\n", rc, disk.SectorSize, disk.SectorShift);
    free(sg);
    return 0;
}
EOF

cat > /srv/lanes/EXP-U33/harness/h2_xenvbd_numqueues_poll.c <<'EOF'
#include <stdio.h>
#include <stdint.h>
#include <stdlib.h>
#include <string.h>
#include <stdbool.h>

static uint32_t FrontendSetNumQueues(uint32_t max_queues, const char *xs_val, bool fixed) {
    uint32_t backend_max = (uint32_t)strtoul(xs_val, NULL, 10);
    if (fixed && backend_max == 0) backend_max = 1;
    return max_queues < backend_max ? max_queues : backend_max;
}

static uint32_t BlkifRingPollDpcSteps(uint32_t req_prod_pvt, uint32_t rsp_cons,
                                      uint32_t rsp_prod, uint32_t ring_size, bool fixed) {
    uint32_t steps = 0;
    const uint32_t batch = ring_size / 4;
    bool retry;
    do {
        retry = false;
        if (fixed) {
            uint32_t avail = rsp_prod - rsp_cons;
            uint32_t pending = req_prod_pvt - rsp_cons;
            if (avail > pending || avail > ring_size) {
                printf("FIXED: BlkifRingPoll rejected invalid rsp_prod=%u (rsp_cons=%u req_prod=%u)\n",
                       rsp_prod, rsp_cons, req_prod_pvt);
                break;
            }
        }
        uint32_t start = rsp_cons;
        while (rsp_cons != rsp_prod && !retry) {
            rsp_cons++;
            steps++;
            if (rsp_cons - start > batch) retry = true;
            if (steps >= 1000000u) {
                printf("STOCK: BlkifRingDpc hit >1,000,000 iterations at DISPATCH_LEVEL (DPC_WATCHDOG_VIOLATION)!\n");
                return steps;
            }
        }
    } while (retry);
    return steps;
}

int main(int argc, char **argv) {
    const char *mode = argc > 1 ? argv[1] : "div0-stock";
    if (strcmp(mode, "div0-stock") == 0 || strcmp(mode, "div0-fixed") == 0) {
        bool fixed = strcmp(mode, "div0-fixed") == 0;
        uint32_t nq = FrontendSetNumQueues(4, "0", fixed);
        uint32_t idx = 7u % nq;
        printf("NumQueues=%u idx=%u\n", nq, idx);
    } else if (strcmp(mode, "poll-stock") == 0 || strcmp(mode, "poll-fixed") == 0) {
        bool fixed = strcmp(mode, "poll-fixed") == 0;
        uint32_t steps = BlkifRingPollDpcSteps(1, 0, 0x80000000u, 32, fixed);
        printf("poll steps=%u\n", steps);
    }
    return 0;
}
EOF

cat > /srv/lanes/EXP-U33/harness/h3_xenvif_rx_tx_ctrl.c <<'EOF'
#include <stdio.h>
#include <stdint.h>
#include <stdlib.h>
#include <string.h>
#include <stdbool.h>

#define PAGE_SIZE 4096u
#define NETRXF_more_data 2u
#define NETRXF_extra_info 8u
#define XEN_NETIF_EXTRA_FLAG_MORE 1u

typedef struct MDL {
    struct MDL *Next;
    uint8_t *MappedSystemVa;
    uint32_t ByteOffset;
    uint32_t ByteCount;
} MDL;

typedef struct {
    MDL Mdl;
    uint32_t Length;
    uint8_t Page[PAGE_SIZE];
} RX_PKT;

typedef struct {
    uint16_t id;
    uint16_t offset;
    uint16_t flags;
    int16_t status;
} netif_rx_rsp;

typedef struct {
    uint8_t type;
    uint8_t flags;
    uint16_t gso_size;
} netif_extra;

static int g_allocs = 0, g_frees = 0;

static RX_PKT *alloc_pkt(void) {
    RX_PKT *p = calloc(1, sizeof(RX_PKT));
    p->Mdl.MappedSystemVa = p->Page;
    g_allocs++;
    return p;
}
static void free_mdl_chain(MDL *m) {
    while (m) {
        MDL *next = m->Next;
        RX_PKT *p = (RX_PKT *)m;
        free(p);
        g_frees++;
        m = next;
    }
}

static void process_packet(RX_PKT *pkt, bool fixed) {
    MDL *payload_mdl = &pkt->Mdl;
    uint32_t payload_len = pkt->Length;
    RX_PKT *new_pkt = alloc_pkt();
    bool parsed = (payload_len >= 14);
    if (!parsed) {
        free_mdl_chain(&new_pkt->Mdl);
        if (fixed) {
            if (payload_mdl != NULL) free_mdl_chain(payload_mdl);
        } else {
            if (payload_len != 0) free_mdl_chain(payload_mdl);
        }
        return;
    }
    free_mdl_chain(&new_pkt->Mdl);
    free_mdl_chain(payload_mdl);
}

static void rx_poll_batch(netif_rx_rsp *rsps, int n, bool fixed) {
    RX_PKT *pkt = NULL;
    MDL *tail = NULL;
    bool extra = false, eop = true, err = false;
    uint32_t info = 0;

    for (int i = 0; i < n; i++) {
        RX_PKT *frag_pkt = alloc_pkt();
        if (extra) {
            netif_extra *ex = (netif_extra *)&rsps[i];
            free_mdl_chain(&frag_pkt->Mdl);
            if (fixed) {
                if (ex->type < 32) info |= (1u << ex->type);
                else err = true;
            } else {
                info |= (1 << ex->type);
            }
            extra = (ex->flags & XEN_NETIF_EXTRA_FLAG_MORE) != 0;
        } else {
            uint16_t off = rsps[i].offset;
            int16_t st = rsps[i].status;
            if (st < 0 || (fixed && st == 0) || off >= PAGE_SIZE || (uint32_t)off + (uint32_t)st > PAGE_SIZE) {
                err = true;
                off = 0; st = 0;
            }
            frag_pkt->Mdl.ByteOffset = off;
            frag_pkt->Mdl.ByteCount = (uint32_t)st;
            if (!pkt) {
                pkt = frag_pkt;
                tail = &pkt->Mdl;
                pkt->Length = (uint32_t)st;
            } else {
                tail->Next = &frag_pkt->Mdl;
                tail = &frag_pkt->Mdl;
                pkt->Length += (uint32_t)st;
            }
            eop = (rsps[i].flags & NETRXF_more_data) == 0;
            extra = (rsps[i].flags & NETRXF_extra_info) != 0;
        }
        if (eop && !extra) {
            if (err) free_mdl_chain(&pkt->Mdl);
            else process_packet(pkt, fixed);
            pkt = NULL; tail = NULL; err = false; info = 0;
        }
    }
    if (fixed && pkt != NULL) {
        free_mdl_chain(&pkt->Mdl);
        pkt = NULL;
    }
}

static void tx_rsp_id_test(uint16_t id, bool fixed) {
    void **pending = calloc(1024, sizeof(void *));
    if (fixed && id >= 1024) {
        printf("FIXED: TransmitterRingPoll rejected rsp->id=%u\n", id);
        free(pending);
        return;
    }
    void *frag = pending[id];
    pending[id] = NULL;
    printf("STOCK: frag=%p\n", frag);
    free(pending);
}

static int controller_wait_test(bool fixed) {
    int polls = 0;
    const uint64_t max_ms = 5000;
    uint64_t elapsed_ms = 0;
    for (;;) {
        polls++;
        bool wait_timed_out = false;
        elapsed_ms += 10;
        if (fixed) {
            if (elapsed_ms > max_ms) {
                printf("FIXED: ControllerGetResponse timed out after %llu ms (%d wakes)\n",
                       (unsigned long long)elapsed_ms, polls);
                return polls;
            }
        } else {
            if (wait_timed_out) {
                if (elapsed_ms > max_ms) break;
            }
            if (polls >= 10000) {
                printf("STOCK: ControllerGetResponse spun 10000 iterations (%llu ms) at DISPATCH_LEVEL holding spinlock!\n",
                       (unsigned long long)elapsed_ms);
                return polls;
            }
        }
    }
    return polls;
}

int main(int argc, char **argv) {
    const char *m = argc > 1 ? argv[1] : "zero-stock";
    if (strcmp(m, "zero-stock") == 0 || strcmp(m, "zero-fixed") == 0) {
        bool fixed = strstr(m, "fixed") != NULL;
        netif_rx_rsp r = { .id = 0, .offset = 0, .flags = 0, .status = 0 };
        rx_poll_batch(&r, 1, fixed);
        printf("%s: allocs=%d frees=%d leaked=%d\n", m, g_allocs, g_frees, g_allocs - g_frees);
    } else if (strcmp(m, "incomp-stock") == 0 || strcmp(m, "incomp-fixed") == 0) {
        bool fixed = strstr(m, "fixed") != NULL;
        netif_rx_rsp r = { .id = 0, .offset = 0, .flags = NETRXF_more_data, .status = 64 };
        rx_poll_batch(&r, 1, fixed);
        printf("%s: allocs=%d frees=%d leaked=%d\n", m, g_allocs, g_frees, g_allocs - g_frees);
    } else if (strcmp(m, "ubshift-stock") == 0 || strcmp(m, "ubshift-fixed") == 0) {
        bool fixed = strstr(m, "fixed") != NULL;
        netif_rx_rsp rs[2] = {
            { .id = 0, .offset = 0, .flags = NETRXF_extra_info, .status = 64 },
            { .id = 33, .offset = 0, .flags = 0, .status = 0 }
        };
        rx_poll_batch(rs, 2, fixed);
        printf("%s: allocs=%d frees=%d leaked=%d\n", m, g_allocs, g_frees, g_allocs - g_frees);
    } else if (strcmp(m, "txid-stock") == 0 || strcmp(m, "txid-fixed") == 0) {
        tx_rsp_id_test(2048, strstr(m, "fixed") != NULL);
    } else if (strcmp(m, "ctrl-stock") == 0 || strcmp(m, "ctrl-fixed") == 0) {
        controller_wait_test(strstr(m, "fixed") != NULL);
    }
    return 0;
}
EOF

cat > /srv/lanes/EXP-U33/harness/h4_xenbus_store_perms.c <<'EOF'
#include <stdio.h>
#include <stdint.h>
#include <stdlib.h>
#include <string.h>
#include <stdbool.h>

#define XENSTORE_PAYLOAD_MAX 4096u

typedef struct { uint16_t Domain; uint8_t Mask; } PERM;

static int StorePermissionToString(PERM *p, char *buf, uint32_t buf_size, uint32_t *used, bool fixed) {
    if (fixed && buf_size < 3) return -1;
    *buf = 'r';
    uint32_t avail = buf_size - 1;
    if (avail == 0) return -1;
    int n = snprintf(buf + 1, avail, "%u", p->Domain);
    if (n < 0 || (uint32_t)n >= avail) return -1;
    uint32_t remaining = avail - (uint32_t)n;
    *used = buf_size - remaining + 1;
    return 0;
}

int main(int argc, char **argv) {
    bool fixed = (argc > 1 && strcmp(argv[1], "--fixed") == 0);
    const int N = 1366;
    PERM *perms = calloc(N, sizeof(PERM));
    for (int i = 0; i < 1364; i++) perms[i].Domain = 0;
    perms[1364].Domain = 10;
    perms[1365].Domain = 65535;

    char *perm_str = calloc(1, XENSTORE_PAYLOAD_MAX);
    char *seg = perm_str;
    uint32_t len = XENSTORE_PAYLOAD_MAX;
    for (int i = 0; i < N; i++) {
        uint32_t used = 0;
        if (StorePermissionToString(&perms[i], seg, len, &used, fixed) != 0) {
            printf("%s: stopped cleanly at entry %d (len=%u)\n", fixed ? "FIXED" : "STOCK", i, len);
            break;
        }
        seg += used;
        len -= used;
    }
    free(perm_str);
    free(perms);
    return 0;
}
EOF

cat > /srv/lanes/EXP-U33/harness/h5_qwt_vchan.c <<'EOF'
#include <stdio.h>
#include <stdint.h>
#include <stdlib.h>
#include <string.h>
#include <stdbool.h>

#define MAX_DATA_CHUNK 65536u

static void test_qrexec_stderr(bool fixed) {
    uint32_t len = MAX_DATA_CHUNK;
    if (fixed) {
        char *buf = malloc(MAX_DATA_CHUNK + 1);
        memset(buf, 'A', len);
        buf[len] = '\0';
        size_t slen = strlen(buf);
        printf("FIXED qrexec-wrapper stderr: safe strlen=%zu\n", slen);
        free(buf);
    } else {
        char *buf = malloc(MAX_DATA_CHUNK);
        memset(buf, 'A', len);
        size_t slen = strlen(buf);
        printf("STOCK qrexec-wrapper stderr: strlen=%zu\n", slen);
        free(buf);
    }
}

__attribute__((noinline)) static int fake_do_send_error(void) { return -1; }

static void test_libxenvchan_write(bool fixed) {
    uint8_t *data = malloc(64);
    memset(data, 0x42, 64);
    size_t pos = 0;
    int sent = fake_do_send_error();
    if (fixed) {
        if (sent < 0) {
            printf("FIXED libxenvchan_write: returned -1 on do_send error\n");
            free(data);
            return;
        }
    }
    pos += (size_t)sent;
    volatile uint8_t b = data[pos];
    printf("STOCK libxenvchan_write: read 0x%02x at pos=%zu\n", b, pos);
    free(data);
}

int main(int argc, char **argv) {
    const char *m = argc > 1 ? argv[1] : "stderr-stock";
    if (strcmp(m, "stderr-stock") == 0) test_qrexec_stderr(false);
    else if (strcmp(m, "stderr-fixed") == 0) test_qrexec_stderr(true);
    else if (strcmp(m, "vchan-stock") == 0) test_libxenvchan_write(false);
    else if (strcmp(m, "vchan-fixed") == 0) test_libxenvchan_write(true);
    return 0;
}
EOF

cat > /srv/lanes/EXP-U33/harness/h6_qwtng_relay.py <<'EOF'
#!/usr/bin/env python3
from urllib.parse import urlsplit

ALLOW = [
    "windowsupdate.com", "update.microsoft.com", "download.microsoft.com",
    "catalog.update.microsoft.com", "microsoft.com", "windows.com",
    "msftncsi.com", "digicert.com", "verisign.com", "symcb.com",
]

def stock_target_of(req_line: str) -> str:
    parts = req_line.split(' ')
    if len(parts) < 2: return ""
    u = parts[1]
    if u.lower().startswith("http://"): u = u[7:]
    elif u.lower().startswith("https://"): u = u[8:]
    slash = u.find('/')
    if slash >= 0: u = u[:slash]
    return u

def stock_allowed(target: str) -> bool:
    if not target: return False
    colon = target.find(':')
    h = (target[:colon] if colon > 0 else target).strip().lower()
    return any(h == s or h.endswith("." + s) for s in ALLOW)

def fixed_allowed(req_line: str) -> bool:
    parts = req_line.split(' ')
    if len(parts) < 2: return False
    method, uri = parts[0].upper(), parts[1]
    if method == "CONNECT":
        if '@' in uri or '/' in uri or '?' in uri or '#' in uri: return False
        host = uri.split(':', 1)[0].lower()
    else:
        p = urlsplit(uri)
        if p.scheme.lower() not in ("http", "https") or p.username is not None or p.password is not None:
            return False
        host = (p.hostname or "").lower()
    return bool(host) and any(host == s or host.endswith("." + s) for s in ALLOW)

tests = [
    ("legit WU", "GET http://download.windowsupdate.com/msdownload/update.cab HTTP/1.1"),
    ("legit CONNECT", "CONNECT fe2cr.update.microsoft.com:443 HTTP/1.1"),
    ("BYPASS userinfo", "GET http://windowsupdate.com:80@evil.example/exfil HTTP/1.1"),
    ("BYPASS query-no-slash", "GET http://evil.example?.windowsupdate.com HTTP/1.1"),
    ("BYPASS frag-no-slash", "GET http://evil.example#.windowsupdate.com HTTP/1.1"),
    ("BYPASS evil CONNECT", "CONNECT evil.example:443 HTTP/1.1"),
]
for name, req in tests:
    t = stock_target_of(req)
    print(f"{name:22s} | stock_target={t!r:40s} | stock_allow={str(stock_allowed(t)):5s} | fixed_allow={str(fixed_allowed(req)):5s}")
EOF

echo "=== COMPILING WITH ASan+UBSan ==="
CFLAGS="-Wall -Wextra -Werror -g -O1 -fsanitize=address,undefined -fno-omit-frame-pointer"
gcc $CFLAGS /srv/lanes/EXP-U33/harness/h1_xenvbd_sector_sg.c -o /srv/lanes/EXP-U33/harness/out/h1
gcc $CFLAGS /srv/lanes/EXP-U33/harness/h2_xenvbd_numqueues_poll.c -o /srv/lanes/EXP-U33/harness/out/h2
gcc $CFLAGS /srv/lanes/EXP-U33/harness/h3_xenvif_rx_tx_ctrl.c -o /srv/lanes/EXP-U33/harness/out/h3
gcc $CFLAGS /srv/lanes/EXP-U33/harness/h4_xenbus_store_perms.c -o /srv/lanes/EXP-U33/harness/out/h4
gcc $CFLAGS /srv/lanes/EXP-U33/harness/h5_qwt_vchan.c -o /srv/lanes/EXP-U33/harness/out/h5

run_case() {
  local label="$1"; shift
  echo "=== $label ==="
  set +e
  ASAN_OPTIONS=detect_leaks=1:halt_on_error=1 UBSAN_OPTIONS=print_stacktrace=1:halt_on_error=1 "$@" > /tmp/u33_hc.out 2>&1
  local rc=$?
  set -e
  head -n 22 /tmp/u33_hc.out
  echo "EXIT=$rc"
}

run_case "H1 xenvbd live sector-size OOB (STOCK)" /srv/lanes/EXP-U33/harness/out/h1
run_case "H1 xenvbd live sector-size OOB (FIXED)" /srv/lanes/EXP-U33/harness/out/h1 --fixed
run_case "H2 xenvbd multi-queue=0 div0 (STOCK)" /srv/lanes/EXP-U33/harness/out/h2 div0-stock
run_case "H2 xenvbd multi-queue=0 div0 (FIXED)" /srv/lanes/EXP-U33/harness/out/h2 div0-fixed
run_case "H2 xenvbd rsp_prod DPC loop (STOCK)" /srv/lanes/EXP-U33/harness/out/h2 poll-stock
run_case "H2 xenvbd rsp_prod DPC loop (FIXED)" /srv/lanes/EXP-U33/harness/out/h2 poll-fixed
run_case "H3 xenvif rx status==0 leak (STOCK)" /srv/lanes/EXP-U33/harness/out/h3 zero-stock
run_case "H3 xenvif rx status==0 leak (FIXED)" /srv/lanes/EXP-U33/harness/out/h3 zero-fixed
run_case "H3 xenvif rx incomplete packet leak (STOCK)" /srv/lanes/EXP-U33/harness/out/h3 incomp-stock
run_case "H3 xenvif rx incomplete packet leak (FIXED)" /srv/lanes/EXP-U33/harness/out/h3 incomp-fixed
run_case "H3 xenvif extra->type shift UB (STOCK)" /srv/lanes/EXP-U33/harness/out/h3 ubshift-stock
run_case "H3 xenvif extra->type shift UB (FIXED)" /srv/lanes/EXP-U33/harness/out/h3 ubshift-fixed
run_case "H3 xenvif shipped tx rsp->id OOB (STOCK)" /srv/lanes/EXP-U33/harness/out/h3 txid-stock
run_case "H3 xenvif shipped tx rsp->id OOB (FIXED)" /srv/lanes/EXP-U33/harness/out/h3 txid-fixed
run_case "H3 xenvif controller spin (STOCK)" /srv/lanes/EXP-U33/harness/out/h3 ctrl-stock
run_case "H3 xenvif controller spin (FIXED)" /srv/lanes/EXP-U33/harness/out/h3 ctrl-fixed
run_case "H4 xenbus StorePermissionToString OOB (STOCK)" /srv/lanes/EXP-U33/harness/out/h4
run_case "H4 xenbus StorePermissionToString OOB (FIXED)" /srv/lanes/EXP-U33/harness/out/h4 --fixed
run_case "H5 qrexec-wrapper stderr OOB read (STOCK)" /srv/lanes/EXP-U33/harness/out/h5 stderr-stock
run_case "H5 qrexec-wrapper stderr OOB read (FIXED)" /srv/lanes/EXP-U33/harness/out/h5 stderr-fixed
run_case "H5 libxenvchan_write pos+=-1 OOB (STOCK)" /srv/lanes/EXP-U33/harness/out/h5 vchan-stock
run_case "H5 libxenvchan_write pos+=-1 OOB (FIXED)" /srv/lanes/EXP-U33/harness/out/h5 vchan-fixed
echo "=== H6 QWT-NG updates-relay TargetOf/Allowed ==="
python3 /srv/lanes/EXP-U33/harness/h6_qwtng_relay.py
