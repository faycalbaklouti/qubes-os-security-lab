#ifndef LWIPOPTS_H
#define LWIPOPTS_H

#define NO_SYS 1
#define LWIP_SOCKET 0
#define LWIP_NETCONN 0
#define LWIP_TCP 0
#define LWIP_RAW 0
#define LWIP_UDP 1
#define LWIP_DHCP 1
#define LWIP_ARP 1
#define LWIP_STATS 0
#define MEM_ALIGNMENT 8
#define MEM_SIZE 65536
#define PBUF_POOL_SIZE 8
#define PBUF_POOL_BUFSIZE 1536
#define DHCP_OPTIONS_LEN 96U

#endif
