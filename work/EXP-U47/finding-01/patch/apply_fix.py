import sys,re
p=sys.argv[1]; s=open(p).read()
old="""    if (s->bus->dma->aiocb) {
        trace_ide_cancel_dma_sync_remaining();
        for (int i = 0; i < 2; i++) {
            if (s->bus->ifs[i].blk) {
                blk_drain(s->bus->ifs[i].blk);
            }
        }
        assert(s->bus->dma->aiocb == NULL);
    }
"""
new="""    if (s->bus->dma->aiocb) {
        int passes = s->bus->ifs[0].sg.nsg + s->bus->ifs[1].sg.nsg;

        trace_ide_cancel_dma_sync_remaining();
        do {
            for (int i = 0; i < 2; i++) {
                if (s->bus->ifs[i].blk) {
                    blk_drain(s->bus->ifs[i].blk);
                }
            }
        } while (s->bus->dma->aiocb && passes-- > 0);
        assert(s->bus->dma->aiocb == NULL);
    }
"""
assert s.count(old)==1, "anchor"
open(p,"w").write(s.replace(old,new)); print("edited",p)
