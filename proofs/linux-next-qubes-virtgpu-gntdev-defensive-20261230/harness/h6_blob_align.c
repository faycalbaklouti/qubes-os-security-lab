/*
 * virtio-gpu blob size alignment. Compiles the real verify_blob() and asks it
 * to align a host3d blob of SIZE bytes (hex) to the host alignment.
 * usage: h6 SIZE ALIGNMENT
 */
#include "kshim.h"

typedef u32 __u32;
typedef u64 __u64;
#define VIRTGPU_BLOB_MEM_GUEST 0x0001
#define VIRTGPU_BLOB_MEM_HOST3D 0x0002
#define VIRTGPU_BLOB_MEM_HOST3D_GUEST 0x0003
#define VIRTGPU_BLOB_FLAG_USE_CROSS_DEVICE 0x0004
#define VIRTGPU_BLOB_FLAG_USE_MASK 0x0007

/* Layout of include/uapi/drm/virtgpu_drm.h. */
struct drm_virtgpu_resource_create_blob {
	__u32 blob_mem, blob_flags, bo_handle, res_handle;
	__u64 size;
	__u32 pad, cmd_size;
	__u64 cmd, blob_id;
	__u32 blob_hints;
};
struct virtio_gpu_object_params {
	unsigned long size;
	bool blob;
	__u32 ctx_id, blob_mem, blob_flags, blob_hints;
	__u64 blob_id;
};
struct virtio_gpu_fpriv { __u32 ctx_id; };
struct virtio_gpu_device {
	bool has_resource_blob, has_resource_assign_uuid, has_virgl_3d;
	bool has_blob_ctx_id_fix, has_blob_alignment;
	__u32 blob_alignment;
};

#include "verify_blob.inc"

int main(int argc, char **argv)
{
	struct virtio_gpu_device vg = { true, true, true, true, true, 0 };
	struct virtio_gpu_fpriv fp = { 1 };
	struct virtio_gpu_object_params params = { 0 };
	struct drm_virtgpu_resource_create_blob rc = { 0 };
	bool guest = false, host3d = false;
	unsigned long want_ok = 0;
	int ret;

	setvbuf(stdout, NULL, _IONBF, 0);
	if (argc != 3)
		return 2;
	rc.blob_mem = VIRTGPU_BLOB_MEM_HOST3D;
	rc.size = strtoull(argv[1], NULL, 16);
	vg.blob_alignment = strtoul(argv[2], NULL, 10);
	/* The size aligned without wrapping, or 0 when it cannot be. */
	if (!__builtin_add_overflow((unsigned long)rc.size,
				    (unsigned long)(vg.blob_alignment > PAGE_SIZE ? vg.blob_alignment : PAGE_SIZE) - 1,
				    &want_ok))
		want_ok &= ~((unsigned long)(vg.blob_alignment > PAGE_SIZE ? vg.blob_alignment : PAGE_SIZE) - 1);
	else
		want_ok = 0;

	ret = verify_blob(&vg, &fp, &params, &rc, &guest, &host3d);
	if (want_ok) {
		CHECK(ret == 0, "valid size %s returned %d", argv[1], ret);
		CHECK(params.size == want_ok, "size %s aligned to %#lx, want %#lx",
		      argv[1], params.size, want_ok);
	} else {
		CHECK(ret == -EINVAL, "size %s wraps and was accepted as %#lx", argv[1], params.size);
	}
	printf("%s size=%s align=%s\n", harness_failures ? "DEFECT" : "OK", argv[1], argv[2]);
	return harness_failures ? 1 : 0;
}
