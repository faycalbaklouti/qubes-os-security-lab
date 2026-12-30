struct virtio_gpu_vbuffer {
	char *buf;
	int size;

	void *data_buf;
	uint32_t data_size;

	char *resp_buf;
	int resp_size;
	virtio_gpu_resp_cb resp_cb;
	void *resp_cb_data;
	struct virtio_gpu_blob_read_req *blob_read;

	struct virtio_gpu_object_array *objs;
	struct list_head list;

	uint32_t seqno;

	/* guest-bound transfer whose shmem backing needs a CPU sync */
	bool sync_for_cpu;
	bool vbuf_pool;
	bool data_pool;
	bool resp_pool;
};
