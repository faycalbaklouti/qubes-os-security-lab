/* Drives the real vdrm_virtgpu.c from Mesa 26.3.3 (with the qubes-mesa patch
 * applied) against a fake virtio-gpu kernel interface. */
#include <errno.h>
#include <pthread.h>
#include <stdarg.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <sys/mman.h>
#include <unistd.h>
#include <xf86drm.h>

#include "vdrm.h"
#include "drm-uapi/virtgpu_drm.h"
#include "util/log.h"

#ifndef VIRTGPU_PARAM_BLOB_ALIGNMENT
#define VIRTGPU_PARAM_BLOB_ALIGNMENT 9
#endif

#define MEMFD_SZ 0x40000

struct vdrm_device *vdrm_virtgpu_connect(int fd, uint32_t context_type);

static uint64_t blob_alignment;
static uint64_t created_sizes[8];
static int num_created;
static int shmem_fd;

void
mesa_log(enum mesa_log_level level, const char *tag, const char *format, ...)
{
   va_list ap;
   va_start(ap, format);
   fprintf(stderr, "  mesa_log: ");
   vfprintf(stderr, format, ap);
   fprintf(stderr, "\n");
   va_end(ap);
}

int64_t
os_time_get_nano(void)
{
   struct timespec ts;
   clock_gettime(CLOCK_MONOTONIC, &ts);
   return ts.tv_sec * 1000000000ll + ts.tv_nsec;
}

int
drmPrimeFDToHandle(int fd, int prime_fd, uint32_t *handle)
{
   return -1;
}

int
drmPrimeHandleToFD(int fd, uint32_t handle, uint32_t flags, int *prime_fd)
{
   return -1;
}

int
drmIoctl(int fd, unsigned long request, void *arg)
{
   if (request == DRM_IOCTL_VIRTGPU_GETPARAM) {
      struct drm_virtgpu_getparam *p = arg;
      *(uint64_t *)(uintptr_t)p->value = p->param == VIRTGPU_PARAM_BLOB_ALIGNMENT ? blob_alignment : 0;
      return 0;
   }
   if (request == DRM_IOCTL_VIRTGPU_GET_CAPS) {
      struct drm_virtgpu_get_caps *c = arg;
      ((struct virgl_renderer_capset_drm *)(uintptr_t)c->addr)->context_type = 1;
      return 0;
   }
   if (request == DRM_IOCTL_VIRTGPU_RESOURCE_CREATE_BLOB) {
      struct drm_virtgpu_resource_create_blob *b = arg;
      created_sizes[num_created % 8] = b->size;
      num_created++;
      b->bo_handle = num_created;
      return 0;
   }
   if (request == DRM_IOCTL_VIRTGPU_MAP) {
      ((struct drm_virtgpu_map *)arg)->offset = 0;
      return 0;
   }
   return 0;
}

static void
host_sets_offset(uint32_t offset)
{
   pwrite(shmem_fd, &offset, sizeof(offset), offsetof(struct vdrm_shmem, rsp_mem_offset));
}

static void *
late_host(void *unused)
{
   usleep(200 * 1000);
   host_sets_offset(0x100);
   return NULL;
}

static void
release(struct vdrm_device *vdev)
{
   if (!vdev)
      return;
   vdev->funcs->close(vdev);
   free(vdev);
}

static int
is_unmapped(void *addr, size_t len)
{
   unsigned char vec[MEMFD_SZ / 4096];
   return mincore(addr, len, vec) == -1 && errno == ENOMEM;
}

static int
scenario_offset_never(void)
{
   struct vdrm_device *vdev = vdrm_virtgpu_connect(shmem_fd, 1);
   printf("connect=%s\n", vdev ? "device" : "NULL");
   release(vdev);
   return vdev ? 1 : 0;
}

static int
scenario_offset_late(void)
{
   pthread_t t;
   pthread_create(&t, NULL, late_host, NULL);
   struct vdrm_device *vdev = vdrm_virtgpu_connect(shmem_fd, 1);
   pthread_join(t, NULL);
   printf("connect=%s\n", vdev ? "device" : "NULL");
   release(vdev);
   return vdev ? 0 : 1;
}

static int
scenario_offset_valid(void)
{
   host_sets_offset(0x100);
   struct vdrm_device *vdev = vdrm_virtgpu_connect(shmem_fd, 1);
   if (!vdev)
      return 1;
   printf("rsp_mem_len=0x%x\n", vdev->rsp_mem_len);
   int rc = vdev->rsp_mem_len == created_sizes[0] - 0x100 ? 0 : 1;
   release(vdev);
   return rc;
}

static int
scenario_offset_invalid(uint32_t offset)
{
   host_sets_offset(offset);
   struct vdrm_device *vdev = vdrm_virtgpu_connect(shmem_fd, 1);
   printf("offset=0x%x connect=%s\n", offset, vdev ? "device" : "NULL");
   release(vdev);
   return vdev ? 1 : 0;
}

static int
scenario_alignment_not_pot(void)
{
   blob_alignment = 3000;
   host_sets_offset(0x100);
   struct vdrm_device *vdev = vdrm_virtgpu_connect(shmem_fd, 1);
   printf("alignment=3000 connect=%s\n", vdev ? "device" : "NULL");
   release(vdev);
   return vdev ? 1 : 0;
}

static int
scenario_shmem_aligned(void)
{
   blob_alignment = 0x10000;
   host_sets_offset(0x100);
   struct vdrm_device *vdev = vdrm_virtgpu_connect(shmem_fd, 1);
   if (!vdev)
      return 1;
   printf("shmem blob size=0x%lx alignment=0x%lx\n", (unsigned long)created_sizes[0],
          (unsigned long)blob_alignment);
   int rc = created_sizes[0] % blob_alignment ? 1 : 0;
   void *shmem = vdev->shmem;
   vdev->funcs->close(vdev);
   if (!is_unmapped(shmem, created_sizes[0])) {
      printf("shmem mapping is still present after close\n");
      rc = 1;
   }
   free(vdev);
   return rc;
}

static int
scenario_bo_create_wraps(void)
{
   blob_alignment = 4096;
   host_sets_offset(0x100);
   struct vdrm_device *vdev = vdrm_virtgpu_connect(shmem_fd, 1);
   if (!vdev)
      return 1;
   size_t huge = SIZE_MAX - 10;
   struct vdrm_ccmd_req req = {.len = sizeof(req)};
   int before = num_created;
   simple_mtx_init(&vdev->eb_lock, mtx_plain);
   simple_mtx_lock(&vdev->eb_lock);
   uint32_t handle = vdev->funcs->bo_create(vdev, huge, 0, 1, 0, &req);
   simple_mtx_unlock(&vdev->eb_lock);
   int smaller = num_created > before && created_sizes[(num_created - 1) % 8] < huge;
   printf("bo_create(SIZE_MAX-10) handle=%u ioctl_size=%s\n", handle,
          num_created > before ? (smaller ? "wrapped" : "ok") : "none");
   release(vdev);
   return smaller ? 1 : 0;
}

static int
scenario_bo_create_normal(void)
{
   blob_alignment = 4096;
   host_sets_offset(0x100);
   struct vdrm_device *vdev = vdrm_virtgpu_connect(shmem_fd, 1);
   if (!vdev)
      return 1;
   struct vdrm_ccmd_req req = {.len = sizeof(req)};
   simple_mtx_init(&vdev->eb_lock, mtx_plain);
   simple_mtx_lock(&vdev->eb_lock);
   uint32_t handle = vdev->funcs->bo_create(vdev, 5000, 0, 1, 0, &req);
   simple_mtx_unlock(&vdev->eb_lock);
   printf("bo_create(5000) handle=%u size=%lu\n", handle, (unsigned long)created_sizes[(num_created - 1) % 8]);
   int rc = handle && created_sizes[(num_created - 1) % 8] == 8192 ? 0 : 1;
   release(vdev);
   return rc;
}

int
main(int argc, char **argv)
{
   shmem_fd = memfd_create("shmem", 0);
   if (shmem_fd < 0 || ftruncate(shmem_fd, MEMFD_SZ))
      return 2;
   blob_alignment = 4096;
   const char *s = argc > 1 ? argv[1] : "";

   if (!strcmp(s, "offset-never")) return scenario_offset_never();
   if (!strcmp(s, "offset-late")) return scenario_offset_late();
   if (!strcmp(s, "offset-valid")) return scenario_offset_valid();
   if (!strcmp(s, "offset-too-large")) return scenario_offset_invalid(0x5000);
   if (!strcmp(s, "offset-in-header")) return scenario_offset_invalid(4);
   if (!strcmp(s, "offset-at-end")) return scenario_offset_invalid(0x4000);
   if (!strcmp(s, "offset-last-byte")) return scenario_offset_invalid(0x3fff);
   if (!strcmp(s, "alignment-not-pot")) return scenario_alignment_not_pot();
   if (!strcmp(s, "shmem-aligned")) return scenario_shmem_aligned();
   if (!strcmp(s, "bo-create-wraps")) return scenario_bo_create_wraps();
   if (!strcmp(s, "bo-create-normal")) return scenario_bo_create_normal();
   return 2;
}
