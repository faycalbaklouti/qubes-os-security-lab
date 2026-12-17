import json, hashlib, shutil, os, time
L="/srv/qubes-lab/runs/completion-20261212/RESUBMIT-V3-core-admin-1029"
W=L+"/holdfix-move-1042"; P=L+"/ben-threads-2/pr-move"
I="/srv/qubes-lab/runs/completion-20261212/JUDGE-QUEUE/items/RESUBMIT-V3-core-admin-1029-ben2-move-pr.json"
sha=lambda p: hashlib.sha256(open(p,"rb").read()).hexdigest()
ts=time.strftime("%Y%m%dT%H%M%SZ",time.gmtime())
assert sha(P+"/body-final.md").startswith("49e309a5"), sha(P+"/body-final.md")
shutil.copy(P+"/body-final.md", P+"/body-final.prev-"+ts+".md")
assert open(W+"/title-final.txt","rb").read()==open(P+"/title-final.txt","rb").read()
shutil.copy(W+"/body-final.md", P+"/body-final.md")
shutil.copy(W+"/style-final.txt", P+"/style-final.txt")
j=json.load(open(I))
shutil.copy(I, W+"/item.prev-"+ts+".json")
j["planned_sha256"]={"body-final.md":sha(P+"/body-final.md"),"title-final.txt":sha(P+"/title-final.txt")}
C="/srv/qubes-lab/runs/completion-20261212/COUNCIL/"
j["council"]["plan_holdfix_1042"]=[C+"RESUBMIT-V3-core-admin-1029-move-1042-plan/round-%d"%i for i in (1,2,3)]
j["council"]["prose"]=[j["council"]["prose"]] if isinstance(j["council"]["prose"],str) else j["council"]["prose"]
j["council"]["prose"]+= [C+"RESUBMIT-V3-core-admin-1029-ben2-move-body-1042/round-%d"%i for i in (1,2,3)]
j["council"]["prose_last"]=C+"RESUBMIT-V3-core-admin-1029-ben2-move-body-1042/round-3 (clean; body-final.md and title-final.txt are its cut-body-r3.md and cut-title-r3.txt byte for byte)"
j["plan_holdfix_1042"]=W+"/PLAN.md"
j["checks"]["style_body"]=P+"/style-final.txt"
j["checks"]["conflict_1042"]=W+"/conflict-check.txt"
j["models"]["hold fix for #1042: plan, the conflict sentence, fold commands restored from the proof scripts, scope restorations, responses, queue item"]="anthropic/claude-opus-5-5"
j["models"]["hold-fix plan critique rounds 1-3"]="openai/gpt-6.3-astra"
j["models"]["hold-fix cut-only prose rounds 1-3 (cut and reader)"]="openai/gpt-6.3-astra"
j["holdfix_1042"]=("Hold of the pre-judge (round 1) for the conflict with our open QubesOS/qubes-core-admin#1042, answered per ORCHESTRATOR-DECISIONS.md 2026-12-17T20:06Z: "
 "the body now says '#1042 conflicts in `property-pre-set:netvm` (`qubes/vm/mix/net.py`). Once either merges, I'll rebase the other.' No merge order is forced; this PR goes first by default. "
 "Conflict checked: this branch's head 8bea6f57 against #1042's diff applied on the same base fb2b66d8, git merge-tree: 'CONFLICT (content): Merge conflict in qubes/vm/mix/net.py' (both edit on_property_pre_set_netvm; holdfix-move-1042/conflict-check.txt). "
 "Plan council: 3 rounds, round 3 clean; round 2's blocking point (folds without their commands, D2.1 item 5) was fixed by restoring the real commands from the proof scripts (pkg-arm.sh, run-c.sh, exp.sh), output lines unchanged. "
 "Prose: 3 cut-only rounds by GPT 6.3 Astra, all clean. Rounds 1 and 2 cut the scope of the refusal sentence (round 2's reader then read it as 'no handler rejects it', false on the base: on_property_pre_set_netvm already raises QubesVMNotStartedError, before any detach), so Claude Opus 5.5 restored it before the next round; round 3's cut kept it and ships byte for byte with no later edit. "
 "The shipped body also differs from the earlier judged body by the round cuts (shorter wording, no fact removed) and the restored fold commands. Code, branch, bundle, head_commit and tree_hash are unchanged (tree ef1bd7e4, shape round clean). #1042 is not changed from this lane (RESUBMIT-V3-core-admin-3 handles it).")
j["priority"]="maintainer"; j["lane"]="RESUBMIT-V3-core-admin-1029"
json.dump(j, open(I+".tmp","w"), indent=1, ensure_ascii=False); os.replace(I+".tmp", I)
print("updated", I, j["planned_sha256"])
