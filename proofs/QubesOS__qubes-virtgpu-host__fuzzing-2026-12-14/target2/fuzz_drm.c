/*
 * audit Fuzz Target 2: Real virglrenderer C DRM native-context stack
 * (virglrenderer.c + drm_renderer.c + drm_context.c + drm_fence.c +
 *  amdgpu_renderer.c + i915_{renderer,ccmd,resource,object}.c +
 *  msm/panfrost/panthor/asahi) compiled with ASan + UBSan + libFuzzer,
 * with a minimal stateful libdrm / libdrm_amdgpu ioctl-boundary mock so it
 * runs on lab host without physical GPU hardware while preserving exact ABI
 * semantics (including real libdrm_amdgpu's context+0x30 dereference in
 * amdgpu_cs_submit_raw2 and kernel copy_from_user / copy_to_user bounds).
 *
 * Select backend via FUZZ_DRM_DRIVER=amdgpu|i915|msm|panfrost|panthor|asahi
 */
#define _GNU_SOURCE
#include <errno.h>
#include <fcntl.h>
#include <stdbool.h>
#include <stddef.h>
#include <stdint.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <sys/eventfd.h>
#include <sys/ioctl.h>
#include <sys/mman.h>
#include <unistd.h>

#include <xf86drm.h>
#include <amdgpu.h>
#include <amdgpu_drm.h>
#include <i915_drm.h>

#include "virglrenderer.h"
#include "virtgpu_drm.h"

static int g_dev_memfd = -1;
static int g_dmabuf_memfd = -1;
static int g_signalled_efd = -1;
static uint32_t g_next_kms_handle = 1;
static uint32_t g_next_ctx_id = 1;
static uint32_t g_next_syncobj = 1;
static volatile uint8_t g_sink;

struct mock_amdgpu_dev {
   uint32_t magic;
   int fd;
};

/* Matches real libdrm_amdgpu layout where context->id sits at offset 0x30 */
struct mock_amdgpu_ctx {
   uint8_t pad[0x30];
   uint32_t id;
   uint32_t magic;
};

struct mock_amdgpu_bo {
   uint32_t magic;
   uint32_t kms_handle;
   uint64_t alloc_size;
   uint32_t preferred_heap;
   uint64_t alloc_flags;
   struct amdgpu_bo_metadata meta;
};

#define MAX_MOCK_PTRS 512
static void *g_live_bos[MAX_MOCK_PTRS];
static size_t g_num_live_bos;
static void *g_live_ctxs[MAX_MOCK_PTRS];
static size_t g_num_live_ctxs;
static void *g_live_devs[64];
static size_t g_num_live_devs;

static void mock_track_add(void **arr, size_t *n, size_t cap, void *p)
{
   if (*n < cap)
      arr[(*n)++] = p;
}

static bool mock_track_remove(void **arr, size_t *n, void *p)
{
   for (size_t i = 0; i < *n; i++) {
      if (arr[i] == p) {
         arr[i] = arr[--(*n)];
         return true;
      }
   }
   return false;
}

static void mock_gc_leaked(void)
{
   for (size_t i = 0; i < g_num_live_bos; i++)
      free(g_live_bos[i]);
   g_num_live_bos = 0;
   for (size_t i = 0; i < g_num_live_ctxs; i++)
      free(g_live_ctxs[i]);
   g_num_live_ctxs = 0;
}

static const char *wanted_driver(void)
{
   const char *d = getenv("FUZZ_DRM_DRIVER");
   return (d && *d) ? d : "amdgpu";
}

static void mock_global_init(void)
{
   if (g_dev_memfd >= 0)
      return;
   g_dev_memfd = memfd_create("mock-drm-dev", MFD_CLOEXEC);
   if (g_dev_memfd < 0 || ftruncate(g_dev_memfd, 1 << 20) != 0)
      abort();
   g_dmabuf_memfd = memfd_create("mock-dmabuf", MFD_CLOEXEC);
   if (g_dmabuf_memfd < 0 || ftruncate(g_dmabuf_memfd, 65536) != 0)
      abort();
   g_signalled_efd = eventfd(1, EFD_CLOEXEC | EFD_NONBLOCK);
   if (g_signalled_efd < 0)
      abort();
}

static void touch_read(const void *p, size_t n)
{
   const uint8_t *b = (const uint8_t *)p;
   uint8_t acc = 0;
   for (size_t i = 0; i < n; i++)
      acc ^= b[i];
   g_sink = acc;
}

int drmOpenWithType(const char *name, const char *busid, int type)
{
   (void)busid;
   (void)type;
   mock_global_init();
   if (!name || strcmp(name, wanted_driver()) != 0) {
      errno = ENODEV;
      return -1;
   }
   return fcntl(g_dev_memfd, F_DUPFD_CLOEXEC, 3);
}

drmVersionPtr drmGetVersion(int fd)
{
   if (fd < 0 || fcntl(fd, F_GETFD) < 0)
      return NULL;
   drmVersionPtr v = calloc(1, sizeof(*v));
   if (!v)
      return NULL;
   const char *drv = wanted_driver();
   v->version_major = 3;
   v->version_minor = 57;
   v->version_patchlevel = 0;
   v->name = strdup(drv);
   v->name_len = (int)strlen(drv);
   v->date = strdup("20260101");
   v->date_len = 8;
   v->desc = strdup("exp-u35-mock");
   v->desc_len = 12;
   return v;
}

void drmFreeVersion(drmVersionPtr v)
{
   if (!v)
      return;
   free(v->name);
   free(v->date);
   free(v->desc);
   free(v);
}

int drmGetDevice2(int fd, uint32_t flags, drmDevicePtr *device)
{
   (void)flags;
   if (fd < 0 || fcntl(fd, F_GETFD) < 0 || !device)
      return -EINVAL;
   drmDevicePtr d = calloc(1, sizeof(*d));
   if (!d)
      return -ENOMEM;
   d->bustype = DRM_BUS_PCI;
   d->businfo.pci = calloc(1, sizeof(*d->businfo.pci));
   d->deviceinfo.pci = calloc(1, sizeof(*d->deviceinfo.pci));
   d->deviceinfo.pci->vendor_id = 0x8086;
   d->deviceinfo.pci->device_id = 0x9a49;
   d->deviceinfo.pci->revision_id = 1;
   *device = d;
   return 0;
}

void drmFreeDevice(drmDevicePtr *device)
{
   if (!device || !*device)
      return;
   free((*device)->businfo.pci);
   free((*device)->deviceinfo.pci);
   free(*device);
   *device = NULL;
}

int drmPrimeHandleToFD(int fd, uint32_t handle, uint32_t flags, int *prime_fd)
{
   (void)flags;
   if (fd < 0 || fcntl(fd, F_GETFD) < 0 || handle == 0 || !prime_fd) {
      errno = EINVAL;
      return -1;
   }
   int nfd = fcntl(g_dmabuf_memfd, F_DUPFD_CLOEXEC, 3);
   if (nfd < 0)
      return -1;
   *prime_fd = nfd;
   return 0;
}

int drmPrimeFDToHandle(int fd, int prime_fd, uint32_t *handle)
{
   if (fd < 0 || fcntl(fd, F_GETFD) < 0 || prime_fd < 0 ||
       fcntl(prime_fd, F_GETFD) < 0 || !handle) {
      errno = EBADF;
      return -1;
   }
   *handle = g_next_kms_handle++;
   if (*handle == 0)
      *handle = g_next_kms_handle++;
   return 0;
}

int drmCloseBufferHandle(int fd, uint32_t handle)
{
   (void)handle;
   if (fd < 0 || fcntl(fd, F_GETFD) < 0) {
      errno = EBADF;
      return -1;
   }
   return 0;
}

int drmSyncobjCreate(int fd, uint32_t flags, uint32_t *handle)
{
   (void)flags;
   if (fd < 0 || fcntl(fd, F_GETFD) < 0 || !handle)
      return -EINVAL;
   *handle = g_next_syncobj++;
   return 0;
}

int drmSyncobjDestroy(int fd, uint32_t handle)
{
   (void)handle;
   if (fd < 0 || fcntl(fd, F_GETFD) < 0)
      return -EINVAL;
   return 0;
}

int drmSyncobjImportSyncFile(int fd, uint32_t handle, int sync_file_fd)
{
   (void)handle;
   if (fd < 0 || fcntl(fd, F_GETFD) < 0 || sync_file_fd < 0 ||
       fcntl(sync_file_fd, F_GETFD) < 0)
      return -EBADF;
   return 0;
}

int drmSyncobjExportSyncFile(int fd, uint32_t handle, int *sync_file_fd)
{
   (void)handle;
   if (fd < 0 || fcntl(fd, F_GETFD) < 0 || !sync_file_fd)
      return -EINVAL;
   int efd = eventfd(1, EFD_CLOEXEC | EFD_NONBLOCK);
   if (efd < 0)
      return -ENOMEM;
   *sync_file_fd = efd;
   return 0;
}

int drmCommandWrite(int fd, unsigned long drmCommandIndex, void *data, unsigned long size)
{
   if (fd < 0 || fcntl(fd, F_GETFD) < 0) {
      errno = EBADF;
      return -1;
   }
   if (data && size > 0)
      touch_read(data, size);
   if (drmCommandIndex == DRM_AMDGPU_INFO && size >= sizeof(struct drm_amdgpu_info)) {
      struct drm_amdgpu_info *info = (struct drm_amdgpu_info *)data;
      if (info->return_pointer && info->return_size > 0 && info->return_size <= (1U << 20))
         memset((void *)(uintptr_t)info->return_pointer, 0x5a, info->return_size);
   }
   return 0;
}

int drmCommandWriteRead(int fd, unsigned long drmCommandIndex, void *data, unsigned long size)
{
   if (fd < 0 || fcntl(fd, F_GETFD) < 0) {
      errno = EBADF;
      return -1;
   }
   if (data && size > 0)
      touch_read(data, size);
   if (drmCommandIndex == DRM_AMDGPU_GEM_MMAP && size >= sizeof(union drm_amdgpu_gem_mmap)) {
      union drm_amdgpu_gem_mmap *m = (union drm_amdgpu_gem_mmap *)data;
      m->out.addr_ptr = 0;
      return 0;
   }
   return 0;
}

int drmIoctl(int fd, unsigned long request, void *arg)
{
   if (fd < 0 || fcntl(fd, F_GETFD) < 0) {
      errno = EBADF;
      return -1;
   }
   size_t sz = _IOC_SIZE(request);
   if (arg && sz > 0 && (_IOC_DIR(request) & _IOC_WRITE))
      touch_read(arg, sz);

   switch (request) {
   case DRM_IOCTL_GEM_CLOSE:
      return 0;
   case DRM_IOCTL_I915_GEM_CREATE: {
      struct drm_i915_gem_create *c = (struct drm_i915_gem_create *)arg;
      if (c->size == 0 || c->size > (1ULL << 30)) {
         errno = EINVAL;
         return -1;
      }
      c->handle = g_next_kms_handle++;
      return 0;
   }
   case DRM_IOCTL_I915_GEM_CREATE_EXT: {
      struct drm_i915_gem_create_ext *c = (struct drm_i915_gem_create_ext *)arg;
      if (c->size == 0 || c->size > (1ULL << 30)) {
         errno = EINVAL;
         return -1;
      }
      uint64_t ext = c->extensions;
      int depth = 0;
      while (ext && depth++ < 32) {
         const struct i915_user_extension *u = (const void *)(uintptr_t)ext;
         touch_read(u, sizeof(*u));
         ext = u->next_extension;
      }
      c->handle = g_next_kms_handle++;
      return 0;
   }
   case DRM_IOCTL_I915_GEM_CONTEXT_CREATE_EXT: {
      struct drm_i915_gem_context_create_ext *c = (struct drm_i915_gem_context_create_ext *)arg;
      uint64_t ext = c->extensions;
      int depth = 0;
      while (ext && depth++ < 32) {
         const struct drm_i915_gem_context_create_ext_setparam *sp = (const void *)(uintptr_t)ext;
         touch_read(sp, sizeof(*sp));
         if (sp->param.size > 0 && sp->param.value)
            touch_read((const void *)(uintptr_t)sp->param.value, sp->param.size);
         ext = sp->base.next_extension;
      }
      c->ctx_id = g_next_ctx_id++;
      return 0;
   }
   case DRM_IOCTL_I915_QUERY: {
      struct drm_i915_query *q = (struct drm_i915_query *)arg;
      struct drm_i915_query_item *items = (void *)(uintptr_t)q->items_ptr;
      for (uint32_t i = 0; i < q->num_items; i++) {
         touch_read(&items[i], sizeof(items[i]));
         if (items[i].length > 0 && items[i].length <= (1 << 20) && items[i].data_ptr)
            memset((void *)(uintptr_t)items[i].data_ptr, 0x42, (size_t)items[i].length);
         else if (items[i].length == 0)
            items[i].length = 16;
      }
      return 0;
   }
   case DRM_IOCTL_I915_GETPARAM: {
      struct drm_i915_getparam *gp = (struct drm_i915_getparam *)arg;
      if (gp->value)
         *gp->value = 1;
      return 0;
   }
   case DRM_IOCTL_I915_GEM_EXECBUFFER2_WR: {
      struct drm_i915_gem_execbuffer2 *eb = (struct drm_i915_gem_execbuffer2 *)arg;
      if (eb->buffer_count > 0 && eb->buffers_ptr) {
         const struct drm_i915_gem_exec_object2 *objs = (const void *)(uintptr_t)eb->buffers_ptr;
         touch_read(objs, (size_t)eb->buffer_count * sizeof(*objs));
         for (uint32_t i = 0; i < eb->buffer_count; i++) {
            if (objs[i].relocation_count > 0 && objs[i].relocs_ptr) {
               touch_read((const void *)(uintptr_t)objs[i].relocs_ptr,
                          (size_t)objs[i].relocation_count *
                             sizeof(struct drm_i915_gem_relocation_entry));
            }
         }
      }
      if (eb->flags & I915_EXEC_FENCE_OUT) {
         int efd = eventfd(1, EFD_CLOEXEC | EFD_NONBLOCK);
         if (efd < 0) {
            errno = ENOMEM;
            return -1;
         }
         eb->rsvd2 = ((uint64_t)(uint32_t)efd << 32) | (eb->rsvd2 & 0xffffffffULL);
      }
      return 0;
   }
   default:
      if (arg && sz > 0 && (_IOC_DIR(request) & _IOC_READ))
         memset(arg, 0, sz);
      return 0;
   }
}

int amdgpu_device_initialize2(int fd, bool deduplicate_device,
                              uint32_t *major_version, uint32_t *minor_version,
                              amdgpu_device_handle *device_handle)
{
   (void)deduplicate_device;
   if (fd < 0 || fcntl(fd, F_GETFD) < 0 || !device_handle)
      return -EINVAL;
   int dup_fd = fcntl(fd, F_DUPFD_CLOEXEC, 3);
   if (dup_fd < 0)
      return -EBADF;
   struct mock_amdgpu_dev *d = calloc(1, sizeof(*d));
   if (!d) {
      close(dup_fd);
      return -ENOMEM;
   }
   d->magic = 0xA4D60001U;
   d->fd = dup_fd;
   if (major_version)
      *major_version = 3;
   if (minor_version)
      *minor_version = 57;
   *device_handle = (amdgpu_device_handle)d;
   mock_track_add(g_live_devs, &g_num_live_devs, 64, d);
   return 0;
}

int amdgpu_device_deinitialize(amdgpu_device_handle device_handle)
{
   struct mock_amdgpu_dev *d = (struct mock_amdgpu_dev *)device_handle;
   if (!d)
      return -EINVAL;
   mock_track_remove(g_live_devs, &g_num_live_devs, d);
   if (d->fd >= 0)
      close(d->fd);
   free(d);
   return 0;
}

int amdgpu_device_get_fd(amdgpu_device_handle device_handle)
{
   struct mock_amdgpu_dev *d = (struct mock_amdgpu_dev *)device_handle;
   return d ? d->fd : -1;
}

const char *amdgpu_get_marketing_name(amdgpu_device_handle dev)
{
   (void)dev;
   return "audit Mock AMD Radeon";
}

int amdgpu_query_sw_info(amdgpu_device_handle dev, enum amdgpu_sw_info info, void *value)
{
   (void)dev;
   (void)info;
   if (value)
      *(uint32_t *)value = 0xffff8000U;
   return 0;
}

int amdgpu_query_buffer_size_alignment(amdgpu_device_handle dev,
                                       struct amdgpu_buffer_size_alignments *info)
{
   (void)dev;
   if (info) {
      memset(info, 0, sizeof(*info));
      info->size_local = 4096;
      info->size_remote = 4096;
   }
   return 0;
}

int amdgpu_query_gpu_info(amdgpu_device_handle dev, struct amdgpu_gpu_info *info)
{
   (void)dev;
   if (info) {
      memset(info, 0, sizeof(*info));
      info->asic_id = 0x15bf;
      info->family_id = 145;
   }
   return 0;
}

int amdgpu_query_heap_info(amdgpu_device_handle dev, uint32_t heap,
                           uint32_t flags, struct amdgpu_heap_info *info)
{
   (void)dev;
   (void)heap;
   (void)flags;
   if (info) {
      memset(info, 0, sizeof(*info));
      info->heap_size = 512ULL << 20;
      info->max_allocation = 256ULL << 20;
   }
   return 0;
}

int amdgpu_query_hw_ip_info(amdgpu_device_handle dev, unsigned type,
                            unsigned ip_instance, struct drm_amdgpu_info_hw_ip *info)
{
   (void)dev;
   (void)ip_instance;
   if (!info)
      return -EINVAL;
   memset(info, 0, sizeof(*info));
   /* 4 total rings (< AMDGPU_HW_IP_NUM = 9/10) */
   if (type == AMDGPU_HW_IP_GFX || type == AMDGPU_HW_IP_COMPUTE)
      info->available_rings = 0x3;
   return 0;
}

int amdgpu_bo_alloc(amdgpu_device_handle dev,
                    struct amdgpu_bo_alloc_request *alloc_buffer,
                    amdgpu_bo_handle *buf_handle)
{
   (void)dev;
   if (!alloc_buffer || !buf_handle || alloc_buffer->alloc_size == 0 ||
       alloc_buffer->alloc_size > (256ULL << 20))
      return -EINVAL;
   struct mock_amdgpu_bo *bo = calloc(1, sizeof(*bo));
   if (!bo)
      return -ENOMEM;
   bo->magic = 0xB0B01234U;
   bo->kms_handle = g_next_kms_handle++;
   bo->alloc_size = alloc_buffer->alloc_size;
   bo->preferred_heap = alloc_buffer->preferred_heap;
   bo->alloc_flags = alloc_buffer->flags;
   mock_track_add(g_live_bos, &g_num_live_bos, MAX_MOCK_PTRS, bo);
   *buf_handle = (amdgpu_bo_handle)bo;
   return 0;
}

int amdgpu_bo_free(amdgpu_bo_handle buf_handle)
{
   struct mock_amdgpu_bo *bo = (struct mock_amdgpu_bo *)buf_handle;
   if (!bo)
      return 0;
   if (bo->magic != 0xB0B01234U)
      abort();
   bo->magic = 0;
   mock_track_remove(g_live_bos, &g_num_live_bos, bo);
   free(bo);
   return 0;
}

int amdgpu_bo_export(amdgpu_bo_handle buf_handle,
                     enum amdgpu_bo_handle_type type,
                     uint32_t *shared_handle)
{
   struct mock_amdgpu_bo *bo = (struct mock_amdgpu_bo *)buf_handle;
   if (!bo || !shared_handle || bo->magic != 0xB0B01234U)
      return -EINVAL;
   if (type == amdgpu_bo_handle_type_kms || type == amdgpu_bo_handle_type_gem_flink_name) {
      *shared_handle = bo->kms_handle;
      return 0;
   }
   if (type == amdgpu_bo_handle_type_dma_buf_fd) {
      int nfd = fcntl(g_dmabuf_memfd, F_DUPFD_CLOEXEC, 3);
      if (nfd < 0)
         return -ENOMEM;
      *shared_handle = (uint32_t)nfd;
      return 0;
   }
   return -EINVAL;
}

int amdgpu_bo_import(amdgpu_device_handle dev,
                     enum amdgpu_bo_handle_type type,
                     uint32_t shared_handle,
                     struct amdgpu_bo_import_result *output)
{
   (void)dev;
   if (!output)
      return -EINVAL;
   if (type == amdgpu_bo_handle_type_dma_buf_fd) {
      if (fcntl((int)shared_handle, F_GETFD) < 0)
         return -EBADF;
   }
   struct mock_amdgpu_bo *bo = calloc(1, sizeof(*bo));
   if (!bo)
      return -ENOMEM;
   bo->magic = 0xB0B01234U;
   bo->kms_handle = g_next_kms_handle++;
   bo->alloc_size = 4096;
   mock_track_add(g_live_bos, &g_num_live_bos, MAX_MOCK_PTRS, bo);
   output->buf_handle = (amdgpu_bo_handle)bo;
   output->alloc_size = bo->alloc_size;
   return 0;
}

int amdgpu_bo_query_info(amdgpu_bo_handle buf_handle, struct amdgpu_bo_info *info)
{
   struct mock_amdgpu_bo *bo = (struct mock_amdgpu_bo *)buf_handle;
   if (!bo || !info || bo->magic != 0xB0B01234U)
      return -EINVAL;
   memset(info, 0, sizeof(*info));
   info->alloc_size = bo->alloc_size;
   info->phys_alignment = 4096;
   info->preferred_heap = bo->preferred_heap;
   info->alloc_flags = bo->alloc_flags;
   info->metadata = bo->meta;
   return 0;
}

int amdgpu_bo_set_metadata(amdgpu_bo_handle buf_handle, struct amdgpu_bo_metadata *info)
{
   struct mock_amdgpu_bo *bo = (struct mock_amdgpu_bo *)buf_handle;
   if (!bo || !info || bo->magic != 0xB0B01234U)
      return -EINVAL;
   touch_read(info, sizeof(*info));
   bo->meta = *info;
   if (bo->meta.size_metadata > sizeof(bo->meta.umd_metadata))
      bo->meta.size_metadata = sizeof(bo->meta.umd_metadata);
   return 0;
}

int amdgpu_bo_va_op_raw(amdgpu_device_handle dev, amdgpu_bo_handle bo,
                        uint64_t offset, uint64_t size, uint64_t addr,
                        uint64_t flags, uint32_t ops)
{
   (void)dev;
   (void)offset;
   (void)size;
   (void)addr;
   (void)flags;
   (void)ops;
   if (bo) {
      struct mock_amdgpu_bo *mbo = (struct mock_amdgpu_bo *)bo;
      if (mbo->magic != 0xB0B01234U)
         abort();
   }
   return 0;
}

int amdgpu_cs_ctx_create2(amdgpu_device_handle dev, uint32_t priority,
                          amdgpu_context_handle *context)
{
   (void)dev;
   (void)priority;
   if (!context)
      return -EINVAL;
   struct mock_amdgpu_ctx *c = calloc(1, sizeof(*c));
   if (!c)
      return -ENOMEM;
   c->id = g_next_ctx_id++;
   if (c->id == 0)
      c->id = g_next_ctx_id++;
   c->magic = 0xC7C71234U;
   mock_track_add(g_live_ctxs, &g_num_live_ctxs, MAX_MOCK_PTRS, c);
   *context = (amdgpu_context_handle)c;
   return 0;
}

int amdgpu_cs_ctx_free(amdgpu_context_handle context)
{
   struct mock_amdgpu_ctx *c = (struct mock_amdgpu_ctx *)context;
   if (!c)
      return -EINVAL;
   if (c->magic != 0xC7C71234U)
      abort();
   c->magic = 0;
   mock_track_remove(g_live_ctxs, &g_num_live_ctxs, c);
   free(c);
   return 0;
}

int amdgpu_cs_ctx_stable_pstate(amdgpu_context_handle context,
                                uint32_t op, uint32_t flags, uint32_t *out_flags)
{
   (void)op;
   (void)flags;
   const struct mock_amdgpu_ctx *c = (const struct mock_amdgpu_ctx *)context;
   g_sink = (uint8_t)c->id;
   if (out_flags)
      *out_flags = 0;
   return 0;
}

int amdgpu_cs_query_fence_status(struct amdgpu_cs_fence *fence,
                                 uint64_t timeout_ns, uint64_t flags,
                                 uint32_t *expired)
{
   (void)timeout_ns;
   (void)flags;
   const struct mock_amdgpu_ctx *c = (const struct mock_amdgpu_ctx *)fence->context;
   g_sink = (uint8_t)c->id;
   if (expired)
      *expired = 1;
   return 0;
}

int amdgpu_cs_submit_raw2(amdgpu_device_handle dev,
                          amdgpu_context_handle context,
                          uint32_t bo_list_handle,
                          int num_chunks,
                          struct drm_amdgpu_cs_chunk *chunks,
                          uint64_t *seq_no)
{
   (void)dev;
   (void)bo_list_handle;
   /*
    * Exact ABI match to real libdrm_amdgpu.so.1 (0x6698: movd 0x30(%r10), %xmm0):
    * real libdrm_amdgpu unconditionally dereferences context + 0x30 (context->id).
    */
   const uint32_t *ctx_id_ptr = (const uint32_t *)((const char *)context + 0x30);
   uint32_t cid = *ctx_id_ptr;
   g_sink = (uint8_t)cid;

   for (int i = 0; i < num_chunks; i++) {
      touch_read(&chunks[i], sizeof(chunks[i]));
      size_t bytes = (size_t)chunks[i].length_dw * 4;
      if (bytes > 0 && chunks[i].chunk_data) {
         const void *p = (const void *)(uintptr_t)chunks[i].chunk_data;
         touch_read(p, bytes);
         if (chunks[i].chunk_id == AMDGPU_CHUNK_ID_BO_HANDLES &&
             bytes >= sizeof(struct drm_amdgpu_bo_list_in)) {
            const struct drm_amdgpu_bo_list_in *bl = p;
            if (bl->bo_number > 0 && bl->bo_info_ptr)
               touch_read((const void *)(uintptr_t)bl->bo_info_ptr,
                          (size_t)bl->bo_number * bl->bo_info_size);
         }
      }
   }
   if (seq_no)
      *seq_no = 1;
   return 0;
}

void amdgpu_cs_chunk_fence_to_dep(struct amdgpu_cs_fence *fence,
                                  struct drm_amdgpu_cs_chunk_dep *dep)
{
   const struct mock_amdgpu_ctx *c = (const struct mock_amdgpu_ctx *)fence->context;
   memset(dep, 0, sizeof(*dep));
   dep->ctx_id = c->id;
   dep->ip_type = fence->ip_type;
   dep->ip_instance = fence->ip_instance;
   dep->ring = fence->ring;
   dep->handle = fence->fence;
}

void amdgpu_cs_chunk_fence_info_to_data(struct amdgpu_cs_fence_info *fence_info,
                                        struct drm_amdgpu_cs_chunk_data *data)
{
   const struct mock_amdgpu_bo *bo = (const struct mock_amdgpu_bo *)fence_info->handle;
   memset(data, 0, sizeof(*data));
   data->fence_data.handle = bo ? bo->kms_handle : 0;
   data->fence_data.offset = (uint32_t)(fence_info->offset * sizeof(int64_t));
}

int amdgpu_vm_reserve_vmid(amdgpu_device_handle dev, uint32_t flags)
{
   (void)dev;
   (void)flags;
   return 0;
}

int amdgpu_vm_unreserve_vmid(amdgpu_device_handle dev, uint32_t flags)
{
   (void)dev;
   (void)flags;
   return 0;
}

enum fuzz_op {
   OP_SUBMIT_CMD = 0,
   OP_CREATE_BLOB = 1,
   OP_MAP_MUTATE = 2,
   OP_UNMAP = 3,
   OP_CTX_ATTACH = 4,
   OP_CTX_DETACH = 5,
   OP_EXPORT_BLOB = 6,
   OP_CREATE_FENCE = 7,
   OP_RESOURCE_UNREF = 8,
   OP_CTX2_TOGGLE = 9,
   OP_QUERY_CAPS = 10,
};

static void silent_log_cb(enum virgl_log_level_flags level, const char * message, void * user_data)
{
   (void)level;
   (void)message;
   (void)user_data;
}

static void noop_write_context_fence(void *cookie, uint32_t ctx_id,
                                     uint32_t ring_idx, uint64_t fence_id)
{
   (void)cookie;
   (void)ctx_id;
   (void)ring_idx;
   (void)fence_id;
}

static struct virgl_renderer_callbacks g_cbs = {
   .version = 3,
   .write_context_fence = noop_write_context_fence,
};

static bool g_inited;

static void ensure_init(void)
{
   if (g_inited)
      return;
   mock_global_init();
   virgl_set_log_callback(silent_log_cb, NULL, NULL);
   int flags = VIRGL_RENDERER_NO_VIRGL | VIRGL_RENDERER_DRM | VIRGL_RENDERER_ASYNC_FENCE_CB;
   if (virgl_renderer_init(NULL, flags, &g_cbs) != 0)
      abort();
   g_inited = true;
}

static uint16_t rd16(const uint8_t *p)
{
   return (uint16_t)p[0] | ((uint16_t)p[1] << 8);
}

static uint32_t rd32(const uint8_t *p)
{
   return (uint32_t)p[0] | ((uint32_t)p[1] << 8) |
          ((uint32_t)p[2] << 16) | ((uint32_t)p[3] << 24);
}

/* FUZZ_DUMP_INPUT=<path>: write each input to <path> before running it, so an
 * input whose crash also takes down the sanitizer's report can be recovered. */
static void dump_input(const uint8_t *data, size_t size)
{
   const char *path = getenv("FUZZ_DUMP_INPUT");
   if (!path)
      return;
   FILE *f = fopen(path, "wb");
   if (!f)
      return;
   fwrite(data, 1, size, f);
   fclose(f);
}

int LLVMFuzzerTestOneInput(const uint8_t *data, size_t size)
{
   dump_input(data, size);
   ensure_init();

   const char cname[] = "exp-u35";
   if (virgl_renderer_context_create_with_flags(1, VIRTGPU_DRM_CAPSET_DRM,
                                                sizeof(cname), cname) != 0)
      return 0;

   bool ctx2_alive = false;
   bool res_mapped[32] = {false};
   bool res_alive[32] = {false};

   size_t off = 0;
   int steps = 0;
   while (off < size && steps++ < 64) {
      enum fuzz_op op = (enum fuzz_op)(data[off++] % 11);
      switch (op) {
      case OP_SUBMIT_CMD: {
         if (off + 3 > size)
            goto done;
         uint32_t cid = (data[off] & 1) ? 2 : 1;
         size_t blen = rd16(&data[off + 1]) & 0x0ffc;
         off += 3;
         if (blen > size - off)
            blen = (size - off) & ~(size_t)3;
         void *buf = malloc(blen ? blen : 4);
         if (!buf)
            goto done;
         if (blen)
            memcpy(buf, &data[off], blen);
         else
            memset(buf, 0, 4);
         off += blen;
         virgl_renderer_submit_cmd(buf, (int)cid, (int)(blen / 4));
         free(buf);
         break;
      }
      case OP_CREATE_BLOB: {
         if (off + 12 > size)
            goto done;
         uint32_t res_id = 1 + (data[off] % 30);
         uint32_t cid = (data[off + 1] % 3);
         uint32_t blob_mem = 1 + (data[off + 2] % 3);
         uint32_t blob_flags = data[off + 3] & 0x0f;
         uint64_t blob_id = rd32(&data[off + 4]);
         uint64_t bsize = rd32(&data[off + 8]);
         off += 12;
         /* Cap size to 2 MiB to avoid intentional multi-GiB memfd OOMs while
          * preserving small sizes (0, 8, 16, 80, 88, 4096) that test underflows */
         if (bsize > (2ULL << 20))
            bsize &= 0x1fffffULL;
         struct virgl_renderer_resource_create_blob_args args = {
            .res_handle = res_id,
            .ctx_id = cid,
            .blob_mem = blob_mem,
            .blob_flags = blob_flags,
            .blob_id = blob_id,
            .size = bsize,
         };
         if (virgl_renderer_resource_create_blob(&args) == 0)
            res_alive[res_id] = true;
         break;
      }
      case OP_MAP_MUTATE: {
         if (off + 6 > size)
            goto done;
         uint32_t res_id = 1 + (data[off] % 30);
         uint32_t moff = rd16(&data[off + 1]);
         uint8_t mlen = data[off + 3] & 0x1f;
         bool keep_mapped = (data[off + 4] & 1) != 0;
         off += 5;
         void *map = NULL;
         uint64_t msz = 0;
         if (res_mapped[res_id]) {
            virgl_renderer_resource_unmap(res_id);
            res_mapped[res_id] = false;
         }
         if (virgl_renderer_resource_map(res_id, &map, &msz) == 0 && map && msz > 0) {
            res_mapped[res_id] = true;
            if (mlen > 0 && off + mlen <= size) {
               size_t pos = moff % (size_t)msz;
               size_t avail = (size_t)msz - pos;
               size_t n = mlen < avail ? mlen : avail;
               memcpy((uint8_t *)map + pos, &data[off], n);
               off += mlen;
            }
            if (!keep_mapped) {
               virgl_renderer_resource_unmap(res_id);
               res_mapped[res_id] = false;
            }
         }
         break;
      }
      case OP_UNMAP: {
         if (off + 1 > size)
            goto done;
         uint32_t res_id = 1 + (data[off++] % 30);
         if (virgl_renderer_resource_unmap(res_id) == 0)
            res_mapped[res_id] = false;
         break;
      }
      case OP_CTX_ATTACH: {
         if (off + 2 > size)
            goto done;
         int cid = (data[off++] & 1) ? 2 : 1;
         int res_id = 1 + (data[off++] % 30);
         virgl_renderer_ctx_attach_resource(cid, res_id);
         break;
      }
      case OP_CTX_DETACH: {
         if (off + 2 > size)
            goto done;
         int cid = (data[off++] & 1) ? 2 : 1;
         int res_id = 1 + (data[off++] % 30);
         virgl_renderer_ctx_detach_resource(cid, res_id);
         break;
      }
      case OP_EXPORT_BLOB: {
         if (off + 1 > size)
            goto done;
         uint32_t res_id = 1 + (data[off++] % 30);
         uint32_t fd_type = 0;
         int fd = -1;
         if (virgl_renderer_resource_export_blob(res_id, &fd_type, &fd) == 0) {
            if ((fd_type == VIRGL_RENDERER_BLOB_FD_TYPE_DMABUF ||
                 fd_type == VIRGL_RENDERER_BLOB_FD_TYPE_SHM) && fd >= 0)
               close(fd);
         }
         break;
      }
      case OP_CREATE_FENCE: {
         if (off + 6 > size)
            goto done;
         uint32_t cid = (data[off] & 1) ? 2 : 1;
         uint32_t flags = data[off + 1];
         uint32_t ring_idx = data[off + 2];
         uint64_t fence_id = rd16(&data[off + 3]) + 1;
         off += 5;
         virgl_renderer_context_create_fence(cid, flags, ring_idx, fence_id);
         virgl_renderer_poll();
         break;
      }
      case OP_RESOURCE_UNREF: {
         if (off + 1 > size)
            goto done;
         uint32_t res_id = 1 + (data[off++] % 30);
         if (res_mapped[res_id]) {
            virgl_renderer_resource_unmap(res_id);
            res_mapped[res_id] = false;
         }
         virgl_renderer_resource_unref(res_id);
         res_alive[res_id] = false;
         break;
      }
      case OP_CTX2_TOGGLE: {
         if (off + 2 > size)
            goto done;
         uint32_t cflags = data[off++];
         bool toggle = (data[off++] & 1) != 0;
         if (ctx2_alive && toggle) {
            virgl_renderer_context_destroy(2);
            ctx2_alive = false;
         } else if (!ctx2_alive) {
            if (virgl_renderer_context_create_with_flags(2, cflags, sizeof(cname), cname) == 0)
               ctx2_alive = true;
         }
         break;
      }
      case OP_QUERY_CAPS: {
         if (off + 2 > size)
            goto done;
         uint32_t set = data[off++] % 8;
         uint32_t ver = data[off++] % 4;
         uint32_t max_ver = 0, max_sz = 0;
         virgl_renderer_get_cap_set(set, &max_ver, &max_sz);
         if (max_sz > 0 && max_sz <= 65536) {
            void *cbuf = calloc(1, max_sz);
            if (cbuf) {
               virgl_renderer_fill_caps(set, ver, cbuf);
               free(cbuf);
            }
         }
         break;
      }
      }
   }

done:
   for (uint32_t r = 1; r < 32; r++) {
      if (res_mapped[r])
         virgl_renderer_resource_unmap(r);
      if (res_alive[r])
         virgl_renderer_resource_unref(r);
   }
   if (ctx2_alive)
      virgl_renderer_context_destroy(2);
   virgl_renderer_context_destroy(1);
   mock_gc_leaked();
   return 0;
}
