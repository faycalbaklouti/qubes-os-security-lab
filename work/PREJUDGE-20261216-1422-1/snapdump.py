import json,sys,textwrap
d=json.load(open(sys.argv[1]))
def nodes(x):
    if isinstance(x,dict): return x.get('nodes',[])
    return x or []
print('state',d['state'],'head',d['headRefOid'],'title',d['title'],'updated',d['updatedAt'])
for c in nodes(d.get('comments')):
    a=c.get('author'); a=a.get('login') if isinstance(a,dict) else a
    print('COMMENT',a,c.get('createdAt'),c.get('updatedAt'),'\n   ',textwrap.shorten(c.get('body',''),700))
for r in nodes(d.get('reviews')):
    a=r.get('author'); a=a.get('login') if isinstance(a,dict) else a
    print('REVIEW',a,r.get('state'),r.get('submittedAt') or r.get('createdAt'),r.get('updatedAt'),textwrap.shorten(r.get('body','') or '',300))
    for ic in nodes(r.get('comments')):
        b=ic.get('author'); b=b.get('login') if isinstance(b,dict) else b
        print('   INLINE',ic.get('databaseId') or ic.get('id'),b,ic.get('createdAt'),ic.get('updatedAt'),ic.get('path'),ic.get('line') or ic.get('originalLine'),'reply_to',(ic.get('replyTo') or {}).get('databaseId') if isinstance(ic.get('replyTo'),dict) else ic.get('replyTo'),'\n      ',textwrap.shorten(ic.get('body',''),900))
print('commits',[ (c.get('commit') or c).get('oid') if isinstance(c,dict) else c for c in nodes(d.get('commits'))])
