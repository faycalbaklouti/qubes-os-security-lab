#line 550 "src/xenbus/gnttab.c"
static NTSTATUS
GnttabRevokeForeignAccess(
    _In_ PINTERFACE             Interface,
    _In_ PXENBUS_GNTTAB_CACHE   Cache,
    _In_ BOOLEAN                Locked,
    _In_ PXENBUS_GNTTAB_ENTRY   Entry
    )
{
    PXENBUS_GNTTAB_CONTEXT      Context = Interface->Context;
    PXENBUS_GNTTAB_FRAME        Frame;
    ULONG                       Index;
    volatile SHORT              *flags;
    ULONG                       Attempt;
    NTSTATUS                    status;

    ASSERT3U(Entry->Magic, ==, XENBUS_GNTTAB_ENTRY_MAGIC);
    ASSERT3U(Entry->Reference, >=, XENBUS_GNTTAB_RESERVED_ENTRY_COUNT);
    ASSERT3U(Entry->Reference, <, (Context->FrameIndex + 1) * XENBUS_GNTTAB_ENTRY_PER_FRAME);

    Frame = &Context->Frame[Entry->Reference / XENBUS_GNTTAB_ENTRY_PER_FRAME];
    Index = Entry->Reference % XENBUS_GNTTAB_ENTRY_PER_FRAME;

    flags = (volatile SHORT *)&Frame->Entry[Index].flags;

    for (Attempt = 0; Attempt < 100; Attempt++) {
        uint16_t    Old;
        uint16_t    New;

        Old = *flags;
        Old &= ~(GTF_reading | GTF_writing);

        New = Old & ~GTF_permit_access;

        if (InterlockedCompareExchange16(flags, New, Old) == Old)
            break;

        SchedYield();
    }

    status = STATUS_UNSUCCESSFUL;
    if (Attempt == 100)
        goto fail1;

    RtlZeroMemory(&Frame->Entry[Index], sizeof (grant_entry_v1_t));
    RtlZeroMemory(&Entry->Entry, sizeof (grant_entry_v1_t));

    XENBUS_CACHE(Put,
                 &Context->CacheInterface,
                 Cache->Cache,
                 Entry,
                 Locked);

    return STATUS_SUCCESS;

fail1:
    Error("fail1 (%08x)\n", status);

    return status;
}
