
#include <errno.h>
#include <fcntl.h>
#include <signal.h>
#include <stdint.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <sys/mman.h>
#include <sys/wait.h>
#include <unistd.h>

#include "virgl_context.h"
#include "virgl_resource.h"
#include "drm/drm_context.h"
#include "drm/i915/i915_renderer.h"
#include "drm/i915/i915_proto.h"

static void run_case_map_failed_sigsegv(void)
{
   int null_fd = open("/dev/null", O_RDWR);
   if (null_fd < 0) {
      perror("open /dev/null");
      _exit(2);
   }

   if (virgl_resource_table_init(NULL) != 0) {
      fprintf(stderr, "virgl_resource_table_init failed\n");
      _exit(3);
   }

   struct virgl_context *ctx = i915_renderer_create(null_fd, 0, "repro");
   if (!ctx) {
      fprintf(stderr, "i915_renderer_create failed\n");
      _exit(4);
   }
   struct drm_context *dctx = to_drm_context(ctx);

   /* Simulates VIRTIO_GPU_BLOB_MEM_GUEST without USE_SHAREABLE:
    * virgl_resource_create_from_iov() leaves res->fd_type = INVALID, res->fd = -1. */
   struct virgl_resource *res = virgl_resource_create_from_iov(1, NULL, 0);
   if (!res) {
      fprintf(stderr, "virgl_resource_create_from_iov failed\n");
      _exit(5);
   }

   printf("[case1] before attach: res->fd=%d res->fd_type=%d dctx->shmem=%p\n",
          res->fd, (int)res->fd_type, (void *)dctx->shmem);
   fflush(stdout);

   ctx->attach_resource(ctx, res);

   printf("[case1] after attach: dctx->shmem=%p (MAP_FAILED=%p)\n",
          (void *)dctx->shmem, MAP_FAILED);
   fflush(stdout);

   /* Now submit I915_CCMD_GEM_SET_MMAP_MODE with nonexistent res_id=0:
    * handler returns 0 without calling drm_context_rsp() or GPU ioctl,
    * then drm_context_submit_cmd_dispatch() runs p_atomic_xchg(&dctx->shmem->seqno, ...). */
   struct i915_ccmd_gem_set_mmap_mode_req req;
   memset(&req, 0, sizeof(req));
   req.hdr.cmd = I915_CCMD_GEM_SET_MMAP_MODE;
   req.hdr.len = sizeof(req);
   req.hdr.seqno = 1;
   req.hdr.rsp_off = 0;
   req.res_id = 0;

   printf("[case1] submitting I915_CCMD_GEM_SET_MMAP_MODE -> expecting SIGSEGV on MAP_FAILED deref...\n");
   fflush(stdout);
   ctx->submit_cmd(ctx, &req, sizeof(req));

   printf("[case1] UNEXPECTED: survived submit_cmd\n");
   _exit(99);
}

static void run_case_short_blob_sigbus(void)
{
   int null_fd = open("/dev/null", O_RDWR);
   if (null_fd < 0) _exit(2);

   if (virgl_resource_table_init(NULL) != 0) _exit(3);

   struct virgl_context *ctx = i915_renderer_create(null_fd, 0, "repro-bus");
   if (!ctx) _exit(4);
   struct drm_context *dctx = to_drm_context(ctx);

   /* Simulates a 4 KiB (0x1000) guest-shareable blob fd imported into virglrenderer. */
   int mfd = memfd_create("guest-blob-4k", MFD_CLOEXEC);
   if (mfd < 0 || ftruncate(mfd, 0x1000) != 0) {
      perror("memfd_create/ftruncate");
      _exit(5);
   }

   struct virgl_resource *res =
      virgl_resource_create_from_fd(2, VIRGL_RESOURCE_FD_DMABUF, mfd, NULL, 0, NULL);
   if (!res) _exit(6);

   ctx->attach_resource(ctx, res);
   printf("[case2] after attach of 0x1000-byte fd: dctx->shmem=%p dctx->blob_size=0x%x dctx->rsp_mem_sz=0x%x\n",
          (void *)dctx->shmem, dctx->blob_size, dctx->rsp_mem_sz);
   fflush(stdout);

   /* Submit I915_CCMD_GETPARAM with rsp_off = 0x1000 (within hardcoded 0x4000, past 0x1000 EOF). */
   struct i915_ccmd_getparam_req req;
   memset(&req, 0, sizeof(req));
   req.hdr.cmd = I915_CCMD_GETPARAM;
   req.hdr.len = sizeof(req);
   req.hdr.seqno = 1;
   req.hdr.rsp_off = 0x1000;
   req.param = 0;

   printf("[case2] submitting I915_CCMD_GETPARAM(rsp_off=0x1000) -> expecting SIGBUS...\n");
   fflush(stdout);
   ctx->submit_cmd(ctx, &req, sizeof(req));

   printf("[case2] UNEXPECTED: survived submit_cmd\n");
   _exit(99);
}

static int run_in_child(const char *label, void (*fn)(void), int expected_sig)
{
   fflush(stdout);
   fflush(stderr);
   pid_t pid = fork();
   if (pid == 0) {
      fn();
      _exit(0);
   }
   int status = 0;
   waitpid(pid, &status, 0);
   if (WIFSIGNALED(status)) {
      int sig = WTERMSIG(status);
      printf("RESULT [%s]: killed by signal %d (%s), expected %d (%s) -> %s\n",
             label, sig, strsignal(sig), expected_sig, strsignal(expected_sig),
             sig == expected_sig ? "CONFIRMED" : "MISMATCH");
      return sig == expected_sig ? 0 : 1;
   }
   printf("RESULT [%s]: exited with code %d (expected signal %d)\n",
          label, WEXITSTATUS(status), expected_sig);
   return 1;
}

int main(void)
{
   int rc1 = run_in_child("i915_map_failed_sigsegv", run_case_map_failed_sigsegv, SIGSEGV);
   int rc2 = run_in_child("i915_short_blob_0x4000_sigbus", run_case_short_blob_sigbus, SIGBUS);
   return (rc1 == 0 && rc2 == 0) ? 0 : 1;
}
