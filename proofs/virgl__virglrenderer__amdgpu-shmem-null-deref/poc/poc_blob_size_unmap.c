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

static int run_case(const char *mode, uint64_t bo_size, uint64_t blob_size)
{
   const char cname[] = "blob-size-check";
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

   if (owned_adj == adj_addr && after_unmap == 1)
      munmap(owned_adj, 4096);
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
   const char *mode = argc > 1 ? argv[1] : "mismatch";
   if (strcmp(mode, "mismatch") == 0)
      return run_case("mismatch", 4096, 65536);
   if (strcmp(mode, "control-exact") == 0)
      return run_case("control-exact", 4096, 4096);
   if (strcmp(mode, "control-unaligned") == 0)
      return run_case("control-unaligned", 256, 4096);
   fprintf(stderr, "usage: %s mismatch|control-exact|control-unaligned\n", argv[0]);
   return 1;
}
