
import json,hashlib,datetime
R='/srv/qubes-lab/runs/completion-20261212'; RL=R+'/RESUBMIT-V3-ISSUES-other-2'
now=datetime.datetime.utcnow().strftime('%Y-%m-%dT%H:%MZ')
def upd(k, title, models_extra, notes):
    p=R+'/JUDGE-QUEUE/items/RESUBMIT-V3-ISSUES-other-2-%s.json'%k
    it=json.load(open(p))
    body=RL+'/ISSUE-%s/body.md'%k
    it['title']=title
    it['council_rounds']=['round-1','round-2','round-3','round-4']
    it['council_record']=[R+'/COUNCIL/RESUBMIT-V3-ISSUES-other-2-%s'%k]
    it['council_result']='round-4 (--kind issue, granted by GRANT-ROUND-4): clean, 0 open reader points; '+R+'/COUNCIL/RESUBMIT-V3-ISSUES-other-2-%s/round-4/SUMMARY.md'%k
    it['responses']=R+'/COUNCIL/RESUBMIT-V3-ISSUES-other-2-%s/round-4/RESPONSES.md'%k
    it['planned_body_sha256']=hashlib.sha256(open(body,'rb').read()).hexdigest()
    it['models'].update(models_extra)
    it['notes']=notes
    it['not_before']=''
    it.pop('lane_hold',None)
    it['updated_at']=now
    json.dump(it,open(p,'w'),indent=1,ensure_ascii=False); open(p,'a').write('\n')
    print(k, it['planned_body_sha256'][:16], it['title'], sorted(it['models']))
upd('qubes-mirage-firewall-238',
 'A DNS-only rule with proto= lets a qube send to any address and port [sec:mid]',
 {'text':'Claude Opus 5.5 (prose_writer.py in a clean context, then revisions and the round-4 cut text by Claude Opus 5.5 in this lane)',
  'text_critique':'Gemini 4 Neon via ai-gateway (round 1, body), GPT 6.3 Astra (round 2, body), GPT 6.3 Astra (round 4, body), Gemini 4 Neon via ai-gateway (round 4, title)'},
 'Council round 4 (granted by the orchestrator, GRANT-ROUND-4) on title and body: clean, 0 open reader points. The body is the round-4 cut text with one fact restored ("I tested this on bare-metal Qubes OS 4.3.2:", which the cut had merged away and which carries the what-was-shown ground) and one skimmed sentence deleted ("The Linux sys-firewall behaves differently."); see round-4/RESPONSES.md. Title: round-4 cut ("firewall" and "client" deleted). style-check --kind issue: 0 failures, 0 warnings. The proof link points at tracker e6bda3776427, whose 243-244/README.md carries the per-step models list for #238. Kept word for word: nobody quoted the old body; palainp\'s #243 refers to "the first point in #238" and "the second point in issue #238", so the numbering 1/2 stays. GitHub snapshot 06:16Z: #238 has only our own 11 Dec comment; #243 is not in the snapshot, so read #238 and #243 live before the PATCH (palainp\'s #243 was open at head 9a2b99ed on 16 Dec).')
upd('qubes-dispvm-fetch-1',
 'qubes-dispvm-fetch --sha256 accepts extra files from the disposable into dom0 [sec:low]',
 {'text':'Claude Opus 5.5 (prose_writer.py in a clean context, then revisions and the round-4 cut text by Claude Opus 5.5 in this lane)',
  'text_critique':'GPT 6.3 Astra (round 1 on the body, round 3 and round 4 on title and body)'},
 'Council round 4 (granted by the orchestrator, GRANT-ROUND-4; --kind issue, which does not gate on what the PR changes) on the exact round-3 text: clean, 0 open reader points. body.md is the round-4 cut text unchanged (5 cuts); the title had no cuts. style-check --kind issue: 0 failures, 0 warnings. The proof link points at tracker e6bda3776427, whose arkenoi__qubes-dispvm-fetch__2/README.md carries the per-step models list for #1. Nobody but us is on the thread: snapshot 06:16Z shows no comments on #1 or #2, so no sentence is quoted.')
