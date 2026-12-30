#!/usr/bin/env python3
"""Copy the exact C functions the harnesses compile out of a git revision.

usage: extract.py GIT_DIR REV OUT_DIR
"""
import re, subprocess, sys

# name -> (path, first line regex, last line, optional)
# A function ends at the first line equal to "}", a struct at "};".
SPEC = {
 "dmabuf_pages_to_sgt": ("drivers/xen/gntdev-dmabuf.c", r"^dmabuf_pages_to_sgt\(", "}", False),
 "dmabuf_exp_ops_mmap": ("drivers/xen/gntdev-dmabuf.c", r"^static int dmabuf_exp_ops_mmap\(", "}", False),
 "dmabuf_exp_from_pages": ("drivers/xen/gntdev-dmabuf.c", r"^static int dmabuf_exp_from_pages\(", "}", False),
 "vm_insert_page": ("mm/memory.c", r"^int vm_insert_page\(", "}", False),
 "struct_evtchn_eventfd": ("drivers/xen/evtchn.c", r"^struct evtchn_eventfd \{", "};", False),
 "evtchn_eventfd_is_active": ("drivers/xen/evtchn.c", r"^static bool evtchn_eventfd_is_active\(", "}", False),
 "evtchn_eventfd_deactivate": ("drivers/xen/evtchn.c", r"^static void evtchn_eventfd_deactivate\(", "}", False),
 "evtchn_eventfd_shutdown": ("drivers/xen/evtchn.c", r"^static void evtchn_eventfd_shutdown\(", "}", False),
 "evtchn_eventfd_release": ("drivers/xen/evtchn.c", r"^static void evtchn_eventfd_release\(", "}", False),
 "evtchn_unbind_case": ("drivers/xen/evtchn.c", r"^\tcase IOCTL_EVTCHN_UNBIND: \{", "\t}", False),
 "evtchn_release": ("drivers/xen/evtchn.c", r"^static int evtchn_release\(", "}", False),
 "vbuf_macros": ("drivers/gpu/drm/virtio/virtgpu_vq.c", r"^#define MAX_INLINE_CMD_SIZE", "#define POOL_VAR_SIZE         (8 * 1024 * 1024)", False),
 "struct_virtio_gpu_vbuffer": ("drivers/gpu/drm/virtio/virtgpu_drv.h", r"^struct virtio_gpu_vbuffer \{", "};", False),
 "virtio_gpu_get_vbuf": ("drivers/gpu/drm/virtio/virtgpu_vq.c", r"^virtio_gpu_get_vbuf\(", "}", False),
 "free_vbuf": ("drivers/gpu/drm/virtio/virtgpu_vq.c", r"^static void free_vbuf\(", "}", False),
 "virtio_gpu_vbuf_to_slab": ("drivers/gpu/drm/virtio/virtgpu_vq.c", r"^(static void )?virtio_gpu_vbuf_to_slab\(", "}", False),
 "virtio_gpu_pool_slot_free": ("drivers/gpu/drm/virtio/virtgpu_vq.c", r"^static void virtio_gpu_pool_slot_free\(", "}", True),
 "virtio_gpu_queue_cursor": ("drivers/gpu/drm/virtio/virtgpu_vq.c", r"^static void virtio_gpu_queue_cursor\(", "}", False),
 "kms_error_ladder": ("drivers/gpu/drm/virtio/virtgpu_kms.c", r"^err_reset_device:", "\treturn ret;", False),
 "verify_blob": ("drivers/gpu/drm/virtio/virtgpu_ioctl.c", r"^static int verify_blob\(", "}", False),
}

def main():
    git, rev, out = sys.argv[1:4]
    for name, (path, start, end, optional) in SPEC.items():
        src = subprocess.run(["git", "-C", git, "show", f"{rev}:{path}"],
                             capture_output=True, text=True, check=True).stdout.split("\n")
        first = next((i for i, l in enumerate(src) if re.search(start, l)), None)
        if first is None:
            if optional:
                continue
            sys.exit(f"{name}: start line not found in {path}")
        # A return type on its own line above the name belongs to the function.
        if first and src[first - 1] and not re.search(r"[;}/{]$|^#|^\s*$", src[first - 1]):
            first -= 1
        last = next(i for i in range(first, len(src)) if src[i] == end)
        with open(f"{out}/{name}.inc", "w") as f:
            f.write("\n".join(src[first:last + 1]) + "\n")

main()
