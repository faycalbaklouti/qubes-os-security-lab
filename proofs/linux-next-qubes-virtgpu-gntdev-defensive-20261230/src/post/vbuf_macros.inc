#define MAX_INLINE_CMD_SIZE   96
#define MAX_INLINE_RESP_SIZE  24
#define VBUFFER_SIZE          (sizeof(struct virtio_gpu_vbuffer) \
			       + MAX_INLINE_CMD_SIZE		 \
			       + MAX_INLINE_RESP_SIZE)
#define POOL_VBUF_SLOTS       256
#define POOL_VBUF_SLOT_SIZE   ALIGN(MAX_INLINE_CMD_SIZE +	\
				    MAX_INLINE_RESP_SIZE, 128)
#define POOL_VAR_SIZE         (8 * 1024 * 1024)
