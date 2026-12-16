
import sys, os, tempfile, unittest.mock as m
xen=m.Mock()
with m.patch.dict(sys.modules,{"xen":xen,"xen.lowlevel":xen.lowlevel,"xen.lowlevel.xc":xen.lowlevel.xc,"xen.lowlevel.xs":xen.lowlevel.xs}):
    import qubes.qmemman.systemstate as ss
import qubes.qmemman.domainstate as ds
MB=1024*1024
X={"1":[2000*MB,3000*MB],"2":[2000*MB,2000*MB]}; free=[100*MB]
st=ss.SystemState(); st.xc=m.Mock(); st.xs=m.Mock()
st.xc.domain_getinfo.side_effect=lambda *a: [{"domid":int(d),"paused":0,"mem_kb":v[0]//1024,"dying":0} for d,v in X.items()]
st.xc.physinfo.side_effect=lambda: {"free_memory":free[0]//1024}
st.xs.read.side_effect=lambda _,p: str(X[p.split("/")[3]][1]//1024) if p.endswith("/static-max") else None
for d,u in (("1",1900),("2",100)):
    o=ds.DomainState(d); o.mem_used=u*MB; o.last_target=2000*MB; st.dom_dict[d]=o
tmp=tempfile.mkdtemp(); m.patch("qubes.config.qmemman_avail_mem_file",os.path.join(tmp,"a")).start()
clock=m.patch.object(ss,"time").start()
n=[0]
def sleep(_):
    n[0]+=1
    if n[0]==5: free[0]=1100*MB
clock.sleep.side_effect=sleep
for t in (1000.0,1010.0,1020.0):
    clock.monotonic.return_value=t; st.xs.write.reset_mock(); st.do_balance()
    if t>1000: free[0]=1300*MB
    w=[c.args for c in st.xs.write.call_args_list if c.args[1].endswith("/target")]
    print("T",t,"sleeps",n[0],"target1 %.3f MiB"%(st.dom_dict["1"].last_target/MB),"maxmem1 %d MiB"%(st.dom_dict["1"].mem_max/MB),"target writes",len(w))
