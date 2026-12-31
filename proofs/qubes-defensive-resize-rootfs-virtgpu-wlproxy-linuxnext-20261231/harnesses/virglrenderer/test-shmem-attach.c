/*
 * Calls the real i915_renderer_attach_resource() of a virglrenderer build with
 * resources that a guest can hand to a DRM context, and prints PASS or FAIL
 * for every check. The amdgpu hook has the same code, but it can only be
 * reached through a context on an AMD GPU, so it is only built.
 */
#include "config.h"

#include <errno.h>
#include <stdbool.h>
#include <stdint.h>
#include <stdio.h>
#include <signal.h>
#include <stdlib.h>
#include <string.h>
#include <sys/mman.h>
#include <sys/wait.h>
#include <unistd.h>

#include "drm/drm_context.h"
#include "drm/i915/i915_resource.h"

static int failures;

static void
check(bool ok, const char *what)
{
   printf("%s: %s\n", ok ? "PASS" : "FAIL", what);
   if (!ok)
      failures++;
}

static int
memfd_of_size(off_t size)
{
   int fd = memfd_create("blob", MFD_CLOEXEC);
   if (fd < 0 || ftruncate(fd, size)) {
      perror("memfd");
      exit(2);
   }
   return fd;
}

static void
attach(struct drm_context *dctx, enum virgl_resource_fd_type type, int fd)
{
   struct virgl_resource res = { .res_id = 1, .fd_type = type, .fd = fd };

   memset(dctx, 0, sizeof(*dctx));
   if (!drm_context_init(dctx, -1, NULL, 0)) {
      fprintf(stderr, "drm_context_init failed\n");
      exit(2);
   }
   i915_renderer_attach_resource(&dctx->base, &res);
}

static bool
touching_the_tail_kills_us(struct drm_context *dctx)
{
   int status;
   pid_t pid = fork();

   if (pid == 0) {
      signal(SIGBUS, SIG_DFL);
      *(volatile uint8_t *)&dctx->rsp_mem[0x2000] = 1;
      _exit(0);
   }
   waitpid(pid, &status, 0);
   return WIFSIGNALED(status) && WTERMSIG(status) == SIGBUS;
}

int
main(void)
{
   struct drm_context dctx;
   int fd;

   puts("== a dmabuf of the size of the shmem");
   fd = memfd_of_size(0x4000);
   attach(&dctx, VIRGL_RESOURCE_FD_DMABUF, fd);
   check(dctx.shmem != NULL && dctx.shmem != MAP_FAILED, "it becomes the shmem");
   check(dctx.rsp_mem_sz == 0x4000 - sizeof(struct i915_shmem), "the response memory is the rest of the blob");
   drm_context_deinit(&dctx);
   close(fd);

   puts("== a dmabuf larger than the shmem");
   fd = memfd_of_size(0x10000);
   attach(&dctx, VIRGL_RESOURCE_FD_DMABUF, fd);
   check(dctx.shmem != NULL && dctx.blob_size == 0x4000, "the first 0x4000 bytes become the shmem");
   drm_context_deinit(&dctx);
   close(fd);

   puts("== a dmabuf of one page");
   fd = memfd_of_size(0x1000);
   attach(&dctx, VIRGL_RESOURCE_FD_DMABUF, fd);
   check(dctx.shmem == NULL, "it is not mapped as the shmem");
   if (dctx.shmem)
      check(!touching_the_tail_kills_us(&dctx), "a guest cannot kill the host with SIGBUS through the response memory");
   drm_context_deinit(&dctx);
   close(fd);

   puts("== a resource without a file descriptor");
   attach(&dctx, VIRGL_RESOURCE_FD_INVALID, -1);
   check(dctx.shmem == NULL, "the shmem stays NULL, not MAP_FAILED");
   drm_context_deinit(&dctx);

   puts("== a dmabuf with an unmappable file descriptor");
   int pipefd[2];
   if (pipe(pipefd))
      return 2;
   attach(&dctx, VIRGL_RESOURCE_FD_DMABUF, pipefd[0]);
   check(dctx.shmem == NULL, "the shmem stays NULL, not MAP_FAILED");
   drm_context_deinit(&dctx);
   close(pipefd[0]);
   close(pipefd[1]);

   puts("== a dmabuf on file descriptor 0");
   fd = memfd_of_size(0x4000);
   close(0);
   if (dup2(fd, 0) != 0)
      return 2;
   attach(&dctx, VIRGL_RESOURCE_FD_DMABUF, 0);
   check(dctx.shmem != NULL && dctx.shmem != MAP_FAILED, "descriptor 0 is a valid descriptor");
   drm_context_deinit(&dctx);
   close(fd);

   puts("== a resource that is not a dmabuf");
   fd = memfd_of_size(0x4000);
   attach(&dctx, VIRGL_RESOURCE_FD_OPAQUE, fd);
   check(dctx.shmem == NULL, "it is not mapped as the shmem");
   drm_context_deinit(&dctx);
   close(fd);

   if (failures == 0)
      puts("all checks passed");
   return failures != 0;
}
