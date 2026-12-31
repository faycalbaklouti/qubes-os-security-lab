#!/usr/bin/env python3
"""Copy the exact C functions the harnesses compile out of a git revision.

usage: extract.py GIT_DIR REV OUT_DIR
"""
import re, subprocess, sys

# name -> (path, first line regex, last line, optional)
# A function ends at the first line equal to "}", a struct at "};".
SPEC = {
 "virtio_gpu_queue_ctrl_sgs": ("drivers/gpu/drm/virtio/virtgpu_vq.c", r"^static int virtio_gpu_queue_ctrl_sgs\(", "}", False),
 "virtio_gpu_discard_vbuf": ("drivers/gpu/drm/virtio/virtgpu_vq.c", r"^static void virtio_gpu_discard_vbuf\(", "}", True),
 "virtio_gpu_reclaim_vbufs": ("drivers/gpu/drm/virtio/virtgpu_vq.c", r"^void virtio_gpu_reclaim_vbufs\(", "}", False),
 "__dma_alloc_linear_pages": ("kernel/dma/mapping.c", r"^static struct page \*\*__dma_alloc_linear_pages\(", "}", False),
 "dma_alloc_linear_pages": ("kernel/dma/mapping.c", r"^struct page \*\*dma_alloc_linear_pages\(", "}", False),
 "__dma_free_linear_pages": ("kernel/dma/mapping.c", r"^static void __dma_free_linear_pages\(", "}", False),
 "dma_free_linear_pages": ("kernel/dma/mapping.c", r"^void dma_free_linear_pages\(", "}", False),
 "struct_virtio_mmio_xen_info": ("drivers/virtio/virtio_mmio_xenbus.c", r"^struct virtio_mmio_xen_info \{", "};", False),
 "virtio_mmio_xen_stop": ("drivers/virtio/virtio_mmio_xenbus.c", r"^static void virtio_mmio_xen_stop\(", "}", False),
 "virtio_mmio_xen_disconnect": ("drivers/virtio/virtio_mmio_xenbus.c", r"^static void virtio_mmio_xen_disconnect\(", "}", False),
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
