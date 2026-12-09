#line 649 "src/xenvif/receiver.c"
static BOOLEAN
ReceiverRingPullup(
    IN      PVOID                   Argument,
    IN      PUCHAR                  DestinationVa,
    IN OUT  PXENVIF_PACKET_PAYLOAD  Payload,
    IN      ULONG                   Length
    )
{
    PMDL                            Mdl;

    Mdl = Payload->Mdl;
    ASSERT3U(Payload->Offset, ==, 0);

    if (Payload->Length < Length)
        goto fail1;

    Payload->Length -= Length;

    while (Length != 0) {
        PUCHAR  SourceVa;
        ULONG   CopyLength;

        ASSERT(Mdl->MdlFlags & MDL_MAPPED_TO_SYSTEM_VA);
        SourceVa = Mdl->MappedSystemVa;
        ASSERT(SourceVa != NULL);

        CopyLength = __min(Mdl->ByteCount, Length);

        RtlCopyMemory(DestinationVa, SourceVa, CopyLength);

        DestinationVa += CopyLength;

        Mdl->ByteOffset += CopyLength;
        Mdl->MappedSystemVa = SourceVa + CopyLength;
        Length -= CopyLength;

        Mdl->ByteCount -= CopyLength;
        if (Mdl->ByteCount == 0) {
            PXENVIF_RECEIVER_RING   Ring = Argument;
            PMDL                    Next;

            Next = Mdl->Next;
            Mdl->Next = NULL;

            __ReceiverRingPutMdl(Ring, Mdl, FALSE);

            Mdl = Next;
        }
    }

    Payload->Mdl = Mdl;

    return TRUE;

fail1:
    return FALSE;
}

#line 2027 "src/xenvif/receiver.c"
_IRQL_requires_(DISPATCH_LEVEL)
static DECLSPEC_NOINLINE ULONG
ReceiverRingPoll(
    IN  PXENVIF_RECEIVER_RING   Ring
    )
{
    PXENVIF_RECEIVER            Receiver;
    PXENVIF_FRONTEND            Frontend;
    ULONG                       Count;

    Receiver = Ring->Receiver;
    Frontend = Receiver->Frontend;

    Count = 0;

    if (!Ring->Enabled || Ring->Paused)
        goto done;

    for (;;) {
        BOOLEAN                 Error;
        BOOLEAN                 Extra;
        ULONG                   Info;
        USHORT                  MaximumSegmentSize;
        XENVIF_PACKET_HASH      Hash;
        PXENVIF_RECEIVER_PACKET Packet;
        uint16_t                flags;
        PMDL                    TailMdl;
        BOOLEAN                 EOP;
        RING_IDX                rsp_prod;
        RING_IDX                rsp_cons;

        Error = FALSE;
        Extra = FALSE;
        Info = 0;
        MaximumSegmentSize = 0;
        RtlZeroMemory(&Hash, sizeof (Hash));
        Packet = NULL;
        flags = 0;
        TailMdl = NULL;
        EOP = TRUE;

        KeMemoryBarrier();

        rsp_prod = Ring->Shared->rsp_prod;
        rsp_cons = Ring->Front.rsp_cons;

        KeMemoryBarrier();

        if (rsp_cons == rsp_prod) {
            RING_IDX WorkToDo;

            RING_FINAL_CHECK_FOR_RESPONSES(&Ring->Front, WorkToDo);
            if (WorkToDo)
                continue;

            break;
        }

        // The backend cannot have produced more responses than there are
        // slots in the ring: don't process any of them if it claims to.
        if (rsp_prod - rsp_cons > RING_SIZE(&Ring->Front)) {
            FrontendIncrementStatistic(Frontend,
                                       XENVIF_RECEIVER_BACKEND_ERRORS,
                                       1);
            break;
        }

        while (rsp_cons != rsp_prod) {
            netif_rx_response_t         *rsp;
            uint16_t                    id;
            PXENVIF_RECEIVER_FRAGMENT   Fragment;
            PMDL                        Mdl;

            rsp = RING_GET_RESPONSE(&Ring->Front, rsp_cons);

            // netback is required to complete requests in order and place
            // the response in the same fragment as the request. This is
            // the only way to figure out the id of an 'extra' fragment.
            id = (uint16_t)(rsp_cons & (RING_SIZE(&Ring->Front) - 1));

            rsp_cons++;
            Ring->ResponsesProcessed++;
            Count++;

            ASSERT3U(id, <=, XENVIF_RECEIVER_MAXIMUM_FRAGMENT_ID);
            Fragment = Ring->Pending[id];
            Ring->Pending[id] = NULL;

            // a response in a slot that has no request
            if (Fragment == NULL) {
                FrontendIncrementStatistic(Frontend,
                                           XENVIF_RECEIVER_BACKEND_ERRORS,
                                           1);
                continue;
            }

            Mdl = Fragment->Context;
            Fragment->Context = NULL;

            (VOID) XENBUS_GNTTAB(RevokeForeignAccess,
                                 &Receiver->GnttabInterface,
                                 Ring->GnttabCache,
                                 TRUE,
                                 Fragment->Entry);
            Fragment->Entry = NULL;

            __ReceiverRingPutFragment(Ring, Fragment);

            ASSERT(Mdl != NULL);

            if (Extra) {
                struct netif_extra_info *extra;

                __ReceiverRingPutMdl(Ring, Mdl, TRUE);

                extra = (struct netif_extra_info *)rsp;
                Info |= (1 << extra->type);

                switch (extra->type) {
                case XEN_NETIF_EXTRA_TYPE_GSO:
                    MaximumSegmentSize = extra->u.gso.size;
                    break;

                case XEN_NETIF_EXTRA_TYPE_HASH:
                    Hash.Algorithm = XENVIF_PACKET_HASH_ALGORITHM_TOEPLITZ;

                    switch (extra->u.hash.type) {
                    case _XEN_NETIF_CTRL_HASH_TYPE_IPV4:
                        Hash.Type = XENVIF_PACKET_HASH_TYPE_IPV4;
                        break;

                    case _XEN_NETIF_CTRL_HASH_TYPE_IPV4_TCP:
                        Hash.Type = XENVIF_PACKET_HASH_TYPE_IPV4_TCP;
                        break;

                    case _XEN_NETIF_CTRL_HASH_TYPE_IPV6:
                        Hash.Type = XENVIF_PACKET_HASH_TYPE_IPV6;
                        break;

                    case _XEN_NETIF_CTRL_HASH_TYPE_IPV6_TCP:
                        Hash.Type = XENVIF_PACKET_HASH_TYPE_IPV6_TCP;
                        break;

                    default:
                        ASSERT(FALSE);
                        Hash.Type = XENVIF_PACKET_HASH_TYPE_NONE;
                        break;
                    }

                    Hash.Value = *(uint32_t *)extra->u.hash.value;
                    break;

                default:
                    ASSERT(FALSE);
                    break;
                }

                Extra = (extra->flags & XEN_NETIF_EXTRA_FLAG_MORE) ? TRUE : FALSE;
            } else {
                PUCHAR      BaseVa;
                uint16_t    offset;
                int16_t     status;

                ASSERT3U(rsp->id, ==, id);

                ASSERT(Mdl->MdlFlags & MDL_MAPPED_TO_SYSTEM_VA);
                BaseVa = Mdl->MappedSystemVa;
                ASSERT(BaseVa != NULL);

                // The backend can change the response at any time, so read
                // it once. The data must lie within the page that was granted.
                offset = *(volatile uint16_t *)&rsp->offset;
                status = *(volatile int16_t *)&rsp->status;

                if (status < 0 ||
                    offset >= PAGE_SIZE ||
                    offset + status > PAGE_SIZE) {
                    Error = TRUE;
                    offset = 0;
                    status = 0;
                }

                Mdl->ByteOffset = offset;

                BaseVa += offset;
                Mdl->MappedSystemVa = BaseVa;

                Mdl->ByteCount = status;

                if (Packet == NULL) {   // SOP
                    Packet = CONTAINING_RECORD(Mdl, XENVIF_RECEIVER_PACKET, Mdl);

                    ASSERT3P(TailMdl, ==, NULL);
                    TailMdl = Mdl;

                    flags = rsp->flags;
                    Packet->Length = Mdl->ByteCount;
                } else {
                    ASSERT3P(Mdl->Next, ==, NULL);

                    ASSERT(TailMdl != NULL);
                    TailMdl->Next = Mdl;
                    TailMdl = Mdl;

                    flags |= rsp->flags;
                    Packet->Length += Mdl->ByteCount;
                }

                EOP = (~rsp->flags & NETRXF_more_data) ? TRUE : FALSE;
                Extra = (rsp->flags & NETRXF_extra_info) ? TRUE : FALSE;
            }

            if (EOP && !Extra) {
                ASSERT(Packet != NULL);

                if (Error) {
                    FrontendIncrementStatistic(Frontend,
                                               XENVIF_RECEIVER_BACKEND_ERRORS,
                                               1);

                    __ReceiverRingReturnPacket(Ring, Packet, TRUE);
                } else {
                    if (Info & (1 << XEN_NETIF_EXTRA_TYPE_GSO)) {
                        ASSERT(MaximumSegmentSize != 0);
                        ASSERT(flags & NETRXF_csum_blank);
                        ASSERT(flags & NETRXF_data_validated);
                        Packet->MaximumSegmentSize = MaximumSegmentSize;
                    }

                    if (Info & (1 << XEN_NETIF_EXTRA_TYPE_HASH)) {
                        ASSERT3U(Hash.Algorithm, ==, XENVIF_PACKET_HASH_ALGORITHM_TOEPLITZ);

                        if (Hash.Algorithm == Ring->Hash.Algorithm &&
                            ((1u << Hash.Type) & Ring->Hash.Types))
                            Packet->Hash = Hash;
                    }

                    Packet->Flags.Value = flags;

                    ASSERT(IsZeroMemory(&Packet->ListEntry, sizeof (LIST_ENTRY)));
                    __ReceiverRingQueuePacket(Ring, Packet);
                }

                Error = FALSE;
                Info = 0;
                MaximumSegmentSize = 0;
                RtlZeroMemory(&Hash, sizeof (Hash));
                Packet = NULL;
                flags = 0;
                TailMdl = NULL;
            }
        }
        ASSERT(!Error);
        ASSERT(!Extra);
        ASSERT3U(Info, ==, 0);
        ASSERT3P(Packet, ==, NULL);
        ASSERT3U(flags, ==, 0);
        ASSERT3U(MaximumSegmentSize, ==, 0);
        ASSERT(IsZeroMemory(&Hash, sizeof (Hash)));
        ASSERT3P(TailMdl, ==, NULL);
        ASSERT(EOP);

        KeMemoryBarrier();

        Ring->Front.rsp_cons = rsp_cons;
    }

    if (!__ReceiverRingIsStopped(Ring))
        ReceiverRingFill(Ring);

    if (Ring->PacketQueue != NULL &&
        KeInsertQueueDpc(&Ring->QueueDpc, NULL, NULL))
        Ring->QueueDpcs++;

done:
    return Count;
}
