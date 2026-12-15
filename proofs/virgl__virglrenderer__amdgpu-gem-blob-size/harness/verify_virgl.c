#define LLVMFuzzerTestOneInput unused_fuzzer_entry
#include "fuzz_drm.c"
#undef LLVMFuzzerTestOneInput

#include <sys/mman.h>
#include "drm_context.h"
#include "amdgpu_virtio_proto.h"

int unused_fuzzer_entry(const uint8_t *data, size_t size);

static int is_page_mapped(void *addr)
{
   unsigned char vec = 0;
   if (mincore(addr, 4096, &vec) == 0)
      return 1;
   return errno == ENOMEM ? 0 : -1;
}

static int submit_gem_new(uint32_t ctx_id, uint32_t seqno, uint64_t blob_id, uint64_t alloc_size)
{
   struct amdgpu_ccmd_gem_new_req req;
   memset(&req, 0, sizeof(req));
   req.hdr.cmd = AMDGPU_CCMD_GEM_NEW;
   req.hdr.len = sizeof(req);
   req.hdr.seqno = seqno;
   req.blob_id = blob_id;
   req.r.alloc_size = alloc_size;
   req.r.phys_alignment = 4096;
   req.r.preferred_heap = AMDGPU_GEM_DOMAIN_GTT;
   return virgl_renderer_submit_cmd(&req, (int)ctx_id, (int)(sizeof(req) / 4));
}

static int create_shmem(uint32_t ctx_id, uint32_t res_id)
{
   struct virgl_renderer_resource_create_blob_args args;
   memset(&args, 0, sizeof(args));
   args.res_handle = res_id;
   args.ctx_id = ctx_id;
   args.blob_mem = VIRGL_RENDERER_BLOB_MEM_HOST3D;
   args.blob_flags = VIRGL_RENDERER_BLOB_FLAG_USE_MAPPABLE;
   args.blob_id = 0;
   args.size = 4096;
   return virgl_renderer_resource_create_blob(&args);
}

static int run_map_unmap(const char *mode, uint64_t bo_size, uint64_t blob_size, int touch_adj)
{
   const char cname[] = "blob-size-unmap";
   int rc = virgl_renderer_context_create_with_flags(
      1, VIRTGPU_DRM_CAPSET_DRM, sizeof(cname), cname);
   if (rc != 0) {
      printf("RESULT %s: context_create failed rc=%d\n", mode, rc);
      return 2;
   }
   rc = create_shmem(1, 1);
   if (rc != 0) {
      printf("RESULT %s: shmem create_blob failed rc=%d\n", mode, rc);
      virgl_renderer_context_destroy(1);
      return 2;
   }
   rc = submit_gem_new(1, 1, 10, bo_size);
   if (rc != 0) {
      printf("RESULT %s: GEM_NEW failed rc=%d\n", mode, rc);
      virgl_renderer_resource_unref(1);
      virgl_renderer_context_destroy(1);
      return 2;
   }

   struct virgl_renderer_resource_create_blob_args bargs;
   memset(&bargs, 0, sizeof(bargs));
   bargs.res_handle = 2;
   bargs.ctx_id = 1;
   bargs.blob_mem = VIRGL_RENDERER_BLOB_MEM_HOST3D;
   bargs.blob_flags = VIRGL_RENDERER_BLOB_FLAG_USE_MAPPABLE;
   bargs.blob_id = 10;
   bargs.size = blob_size;

   int create_rc = virgl_renderer_resource_create_blob(&bargs);
   if (create_rc != 0) {
      printf("RESULT %s: bo_size=%llu blob_size=%llu create_blob=%d\n",
             mode, (unsigned long long)bo_size, (unsigned long long)blob_size, create_rc);
      virgl_renderer_resource_unref(1);
      virgl_renderer_context_destroy(1);
      return 0;
   }

   void *map = NULL;
   uint64_t out_size = 0;
   int map_rc = virgl_renderer_resource_map(2, &map, &out_size);
   if (map_rc != 0 || !map) {
      printf("RESULT %s: create_blob=0 map_rc=%d\n", mode, map_rc);
      virgl_renderer_resource_unref(2);
      virgl_renderer_resource_unref(1);
      virgl_renderer_context_destroy(1);
      return 2;
   }

   uint8_t *adj_addr = (uint8_t *)map + 4096;
   int adj_existed = is_page_mapped(adj_addr);
   void *owned_adj = MAP_FAILED;
   if (adj_existed == 0) {
      owned_adj = mmap(adj_addr, 4096, PROT_READ | PROT_WRITE,
                       MAP_PRIVATE | MAP_ANONYMOUS | MAP_FIXED_NOREPLACE, -1, 0);
      if (owned_adj == adj_addr)
         *(volatile uint64_t *)owned_adj = 0x1122334455667788ULL;
   }
   int before_unmap = is_page_mapped(adj_addr);
   int unmap_rc = virgl_renderer_resource_unmap(2);
   int after_unmap = is_page_mapped(adj_addr);

   printf("RESULT %s: bo_size=%llu blob_size=%llu create_blob=0 map_rc=0 out_size=%llu unmap_rc=%d adj_before=%d adj_after=%d\n",
          mode, (unsigned long long)bo_size, (unsigned long long)blob_size,
          (unsigned long long)out_size, unmap_rc, before_unmap, after_unmap);
   fflush(stdout);

   if (touch_adj && owned_adj == adj_addr) {
      volatile uint64_t v = *(volatile uint64_t *)owned_adj;
      (void)v;
   }
   if (owned_adj == adj_addr && after_unmap == 1)
      munmap(owned_adj, 4096);
   virgl_renderer_resource_unref(2);
   virgl_renderer_resource_unref(1);
   virgl_renderer_context_destroy(1);
   return (before_unmap == 1 && after_unmap == 0) ? 3 : 0;
}

static int run_map_fixed(uint64_t bo_size, uint64_t blob_size, const char *mode)
{
   uint64_t guest_pat = 0x4141414141414141ULL;
   pwrite(g_dev_memfd, &guest_pat, sizeof(guest_pat), 4096);

   size_t arena_sz = 131072;
   uint8_t *arena = mmap(NULL, arena_sz, PROT_READ | PROT_WRITE,
                         MAP_PRIVATE | MAP_ANONYMOUS, -1, 0);
   if (arena == MAP_FAILED)
      return 2;
   volatile uint64_t *host_canary = (volatile uint64_t *)(arena + blob_size);
   *host_canary = 0xDEADBEEFCAFEBABEULL;

   const char cname[] = "blob-size-mapfixed";
   int rc = virgl_renderer_context_create_with_flags(
      1, VIRTGPU_DRM_CAPSET_DRM, sizeof(cname), cname);
   if (rc != 0) return 2;
   if (create_shmem(1, 1) != 0) return 2;
   if (submit_gem_new(1, 1, 10, bo_size) != 0) return 2;

   struct virgl_renderer_resource_create_blob_args bargs;
   memset(&bargs, 0, sizeof(bargs));
   bargs.res_handle = 2;
   bargs.ctx_id = 1;
   bargs.blob_mem = VIRGL_RENDERER_BLOB_MEM_HOST3D;
   bargs.blob_flags = VIRGL_RENDERER_BLOB_FLAG_USE_MAPPABLE;
   bargs.blob_id = 10;
   bargs.size = blob_size;

   int create_rc = virgl_renderer_resource_create_blob(&bargs);
   if (create_rc != 0) {
      printf("RESULT %s: bo_size=%llu blob_size=%llu create_blob=%d canary=0x%016llx\n",
             mode, (unsigned long long)bo_size, (unsigned long long)blob_size,
             create_rc, (unsigned long long)*host_canary);
      virgl_renderer_resource_unref(1);
      virgl_renderer_context_destroy(1);
      munmap(arena, arena_sz);
      return 0;
   }

   int mf_rc = virgl_renderer_resource_map_fixed(2, arena);
   uint64_t canary_after = *host_canary;
   printf("RESULT %s: bo_size=%llu blob_size=%llu create_blob=0 map_fixed_rc=%d canary_before=0xdeadbeefcafebabe canary_after=0x%016llx overwritten=%d\n",
          mode, (unsigned long long)bo_size, (unsigned long long)blob_size,
          mf_rc, (unsigned long long)canary_after,
          canary_after != 0xDEADBEEFCAFEBABEULL ? 1 : 0);
   fflush(stdout);

   virgl_renderer_resource_unref(2);
   virgl_renderer_resource_unref(1);
   virgl_renderer_context_destroy(1);
   munmap(arena, arena_sz);
   return canary_after != 0xDEADBEEFCAFEBABEULL ? 4 : 0;
}

/* GEM_NEW with bo_size, then a blob of blob_size with the given flags; reports
 * only whether virglrenderer accepted the blob. */
static int run_create_only(const char *mode, uint64_t bo_size, uint64_t blob_size,
                               uint32_t flags)
{
   const char cname[] = "blob-size-create";
   int rc = virgl_renderer_context_create_with_flags(
      1, VIRTGPU_DRM_CAPSET_DRM, sizeof(cname), cname);
   if (rc != 0) {
      printf("RESULT %s: context_create failed rc=%d\n", mode, rc);
      return 2;
   }
   if (create_shmem(1, 1) != 0 || submit_gem_new(1, 1, 10, bo_size) != 0) {
      printf("RESULT %s: shmem or GEM_NEW submit failed\n", mode);
      virgl_renderer_context_destroy(1);
      return 2;
   }

   struct virgl_renderer_resource_create_blob_args bargs;
   memset(&bargs, 0, sizeof(bargs));
   bargs.res_handle = 2;
   bargs.ctx_id = 1;
   bargs.blob_mem = VIRGL_RENDERER_BLOB_MEM_HOST3D;
   bargs.blob_flags = flags;
   bargs.blob_id = 10;
   bargs.size = blob_size;

   int create_rc = virgl_renderer_resource_create_blob(&bargs);
   printf("RESULT %s: bo_size=%llu blob_size=%llu flags=0x%x create_blob=%d\n",
          mode, (unsigned long long)bo_size, (unsigned long long)blob_size, flags,
          create_rc);
   if (create_rc == 0)
      virgl_renderer_resource_unref(2);
   virgl_renderer_resource_unref(1);
   virgl_renderer_context_destroy(1);
   return 0;
}

int main(int argc, char **argv)
{
   (void)unused_fuzzer_entry;
   setenv("FUZZ_DRM_DRIVER", "amdgpu", 1);
   ensure_init();
   const char *mode = argc > 1 ? argv[1] : "oversize-unmap";
   if (strcmp(mode, "oversize-unmap") == 0)
      return run_map_unmap(mode, 4096, 65536, 0);
   if (strcmp(mode, "oversize-unmap-touch") == 0)
      return run_map_unmap(mode, 4096, 65536, 1);
   if (strcmp(mode, "undersize-map-fixed") == 0)
      return run_map_fixed(65536, 4096, mode);
   if (strcmp(mode, "control-exact") == 0)
      return run_map_unmap(mode, 4096, 4096, 0);
   if (strcmp(mode, "control-page-rounded") == 0)
      return run_map_unmap(mode, 256, 4096, 0);
   if (strcmp(mode, "control-map-fixed-exact") == 0)
      return run_map_fixed(65536, 65536, mode);
   if (strcmp(mode, "huge-blob") == 0)
      return run_map_unmap(mode, 4096, UINT64_MAX - 15, 0);
   if (strcmp(mode, "unaligned-blob") == 0)
      return run_map_unmap(mode, 4096, 4097, 0);
   if (strcmp(mode, "control-shareable-exact") == 0)
      return run_create_only(mode, 4096, 4096,
                                 VIRGL_RENDERER_BLOB_FLAG_USE_MAPPABLE |
                                 VIRGL_RENDERER_BLOB_FLAG_USE_SHAREABLE);
   if (strcmp(mode, "shareable-oversize") == 0)
      return run_create_only(mode, 4096, 65536,
                                 VIRGL_RENDERER_BLOB_FLAG_USE_MAPPABLE |
                                 VIRGL_RENDERER_BLOB_FLAG_USE_SHAREABLE);
   if (strcmp(mode, "control-large-buffer-exact") == 0)
      return run_create_only(mode, (4ULL << 30) + 4096, (4ULL << 30) + 4096,
                                 VIRGL_RENDERER_BLOB_FLAG_USE_MAPPABLE);
   if (strcmp(mode, "large-buffer-mismatch") == 0)
      return run_create_only(mode, (4ULL << 30) + 4096, 4096,
                                 VIRGL_RENDERER_BLOB_FLAG_USE_MAPPABLE);
   fprintf(stderr, "unknown mode: %s\n", mode);
   return 1;
}
