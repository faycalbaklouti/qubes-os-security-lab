/* Runs the real stubdom-dhcp/dhcpserver.c and the real lwip_receive() from
 * net_lwip.c on top of lwIP 1.3.0 (the version the stubdom is built with). */
#include <stdio.h>
#include <stdlib.h>
#include <string.h>

#include "lwip/init.h"
#include "lwip/mem.h"
#include "lwip/memp.h"
#include "lwip/netif.h"
#include "lwip/pbuf.h"
#include "lwip/udp.h"
#include "lwip/dhcp.h"
#include "lwip/ip.h"
#include "netif/etharp.h"

#include "lwip_receive_extracted.c"

#define UNUSED __attribute__((unused))

void lwip_dhcp_init(struct netif *netif);
void lwip_dhcp_config(const char *param, const char *value);
void recv_from_lwip(void *arg, struct udp_pcb *upcb, struct pbuf *p, struct ip_addr *addr, u16_t port);

static int replies;
static uint8_t reply[sizeof(struct dhcp_msg)];
static int ip_input_calls, ip_input_len, arp_input_calls;

struct udp_pcb *
udp_new(void)
{
   static struct udp_pcb pcb;
   return &pcb;
}

void
udp_recv(struct udp_pcb *pcb UNUSED,
         void (*recv)(void *, struct udp_pcb *, struct pbuf *, struct ip_addr *, u16_t) UNUSED,
         void *recv_arg UNUSED)
{
}

err_t
udp_bind(struct udp_pcb *pcb UNUSED, struct ip_addr *ipaddr UNUSED, u16_t port UNUSED)
{
   return ERR_OK;
}

err_t
udp_sendto(struct udp_pcb *pcb UNUSED, struct pbuf *p, struct ip_addr *dst_ip UNUSED, u16_t dst_port UNUSED)
{
   replies++;
   memset(reply, 0, sizeof(reply));
   pbuf_copy_partial(p, reply, p->tot_len < sizeof(reply) ? p->tot_len : sizeof(reply), 0);
   return ERR_OK;
}

err_t
ip_input(struct pbuf *p, struct netif *inp UNUSED)
{
   ip_input_calls++;
   ip_input_len = p->len;
   pbuf_free(p);
   return ERR_OK;
}

void
etharp_arp_input(struct netif *netif UNUSED, struct eth_addr *ethaddr UNUSED, struct pbuf *p)
{
   arp_input_calls++;
   pbuf_free(p);
}

#define SERVER_ID "10.137.0.1"
#define OFFERED_IP "10.137.0.7"

static void
send_request(const uint8_t *opts, int nopts, int file_field_nopts, const uint8_t *file_opts, int trim)
{
   struct dhcp_msg req;
   struct ip_addr from = {0};
   memset(&req, 0, sizeof(req));
   req.op = DHCP_BOOTREQUEST;
   req.htype = 1;
   req.hlen = 6;
   req.cookie = 0x63538263UL;
   memcpy(req.options, opts, nopts);
   if (file_field_nopts)
      memcpy(req.file, file_opts, file_field_nopts);
   size_t len = trim ? sizeof(req) - DHCP_OPTIONS_LEN + nopts : sizeof(req);
   struct pbuf *p = pbuf_alloc(PBUF_RAW, len, PBUF_RAM);
   memcpy(p->payload, &req, len);
   replies = 0;
   recv_from_lwip(NULL, NULL, p, &from, 68);
}

static uint8_t
reply_type(void)
{
   const struct dhcp_msg *m = (const void *)reply;
   return m->options[2];
}

static int
scenario(const char *name)
{
   const uint32_t ours = inet_addr(OFFERED_IP);
   uint8_t o[DHCP_OPTIONS_LEN];

   if (!strcmp(name, "discover-normal")) {
      const uint8_t opts[] = {53, 1, 1, 50, 4, 10, 137, 0, 9, 255};
      send_request(opts, sizeof(opts), 0, NULL, 0);
      const struct dhcp_msg *m = (const void *)reply;
      printf("replies=%d type=%u yiaddr=%08x ciaddr=%08x\n", replies, reply_type(), m->yiaddr.addr, m->ciaddr.addr);
      return replies == 1 && reply_type() == 2 && m->yiaddr.addr == ours && m->ciaddr.addr == inet_addr("10.137.0.9") ? 0 : 1;
   }
   if (!strcmp(name, "requested-ip-without-address")) {
      const uint8_t opts[] = {53, 1, 1, 50, 0, 255};
      send_request(opts, sizeof(opts), 0, NULL, 1);
      const struct dhcp_msg *m = (const void *)reply;
      printf("replies=%d ciaddr=%08x\n", replies, m->ciaddr.addr);
      return replies == 1 && m->ciaddr.addr == 0 ? 0 : 1;
   }
   if (!strcmp(name, "overload-option-at-end")) {
      memset(o, 0, sizeof(o));
      for (int i = 0; i < 94; i += 2)
         o[i] = 200;
      o[94] = 52;
      o[95] = 1;
      send_request(o, sizeof(o), 0, NULL, 0);
      printf("replies=%d\n", replies);
      return replies == 1 ? 0 : 1;
   }
   if (!strcmp(name, "requested-ip-option-at-end")) {
      memset(o, 0, sizeof(o));
      for (int i = 0; i < 94; i += 2)
         o[i] = 200;
      o[94] = 50;
      o[95] = 4;
      send_request(o, sizeof(o), 0, NULL, 0);
      printf("replies=%d\n", replies);
      return replies == 1 ? 0 : 1;
   }
   if (!strcmp(name, "pad-before-message-type")) {
      const uint8_t opts[] = {0, 53, 1, 3, 50, 4, 10, 137, 0, 99, 255};
      send_request(opts, sizeof(opts), 0, NULL, 0);
      printf("replies=%d (a REQUEST for an address we did not offer must stay unanswered)\n", replies);
      return replies == 0 ? 0 : 1;
   }
   if (!strcmp(name, "request-for-another-server")) {
      const uint8_t opts[] = {53, 1, 3, 54, 4, 10, 137, 0, 200, 50, 4, 10, 137, 0, 7, 255};
      send_request(opts, sizeof(opts), 0, NULL, 0);
      printf("replies=%d (a REQUEST that names another server must stay unanswered)\n", replies);
      return replies == 0 ? 0 : 1;
   }
   if (!strcmp(name, "request-for-this-server")) {
      const uint8_t opts[] = {53, 1, 3, 54, 4, 10, 137, 0, 1, 50, 4, 10, 137, 0, 7, 255};
      send_request(opts, sizeof(opts), 0, NULL, 0);
      printf("replies=%d type=%u\n", replies, reply_type());
      return replies == 1 && reply_type() == 5 ? 0 : 1;
   }
   if (!strcmp(name, "renewal-request")) {
      const uint8_t opts[] = {53, 1, 3, 255};
      send_request(opts, sizeof(opts), 0, NULL, 0);
      printf("replies=%d type=%u\n", replies, reply_type());
      return replies == 1 && reply_type() == 5 ? 0 : 1;
   }
   if (!strcmp(name, "options-in-file-field")) {
      const uint8_t opts[] = {52, 1, 1, 255};
      const uint8_t file[] = {53, 1, 3, 50, 4, 10, 137, 0, 99, 255};
      send_request(opts, sizeof(opts), sizeof(file), file, 0);
      printf("replies=%d (a REQUEST in the file field for another address must stay unanswered)\n", replies);
      return replies == 0 ? 0 : 1;
   }
   return 2;
}

static int
rx_scenario(const char *name)
{
   struct netif netif;
   uint8_t frame[64];
   memset(&netif, 0, sizeof(netif));
   memset(frame, 0, sizeof(frame));

   if (!strcmp(name, "rx-short-frame")) {
      /* leave an IP ethertype behind in the pbuf pool, as a previous packet would */
      struct pbuf *stale = pbuf_alloc(PBUF_RAW, 64, PBUF_POOL);
      memset(stale->payload, 0, 64);
      ((uint8_t *)stale->payload)[12] = 0x08;
      ((uint8_t *)stale->payload)[13] = 0x00;
      pbuf_free(stale);
      lwip_receive(&netif, frame, 6);
      printf("ip_input_calls=%d len=%d\n", ip_input_calls, ip_input_len);
      return ip_input_calls == 0 ? 0 : 1;
   }
   if (!strcmp(name, "rx-ip-frame")) {
      frame[12] = 0x08;
      frame[13] = 0x00;
      lwip_receive(&netif, frame, 60);
      printf("ip_input_calls=%d len=%d\n", ip_input_calls, ip_input_len);
      return ip_input_calls == 1 && ip_input_len == 60 - 14 ? 0 : 1;
   }
   if (!strcmp(name, "rx-arp-frame")) {
      frame[12] = 0x08;
      frame[13] = 0x06;
      lwip_receive(&netif, frame, 60);
      printf("arp_input_calls=%d\n", arp_input_calls);
      return arp_input_calls == 1 ? 0 : 1;
   }
   return 2;
}

int
main(int argc, char **argv)
{
   struct netif netif;
   const char *s = argc > 1 ? argv[1] : "";

   mem_init();
   memp_init();
   pbuf_init();

   memset(&netif, 0, sizeof(netif));
   netif.ip_addr.addr = inet_addr(SERVER_ID);
   lwip_dhcp_config("ip", OFFERED_IP);
   lwip_dhcp_config("gw", SERVER_ID);
   lwip_dhcp_config("netmask", "255.255.255.0");
   lwip_dhcp_config("dns1", SERVER_ID);
   lwip_dhcp_init(&netif);

   if (!strncmp(s, "rx-", 3))
      return rx_scenario(s);
   return scenario(s);
}
