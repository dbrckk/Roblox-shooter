"""Resumable V2 asset upload. Never publishes the experience."""
import argparse
import json
import time
from pathlib import Path
from upload_iron_yard_glb import API, api_request, multipart, env_file
from validate_industrial_pack import validate

def save(path, state):
    tmp=path.with_suffix(".tmp")
    tmp.write_text(json.dumps(state,indent=2)+"\n")
    tmp.replace(path)

def main():
    p=argparse.ArgumentParser()
    p.add_argument("--package",type=Path,required=True)
    p.add_argument("--env-file",type=Path,default=Path("/etc/iron-yard/roblox.env"))
    p.add_argument("--upload",action="store_true")
    a=p.parse_args()
    validate(a.package)
    rows=json.loads((a.package/"catalog.json").read_text())["assets"]
    if not a.upload:
        print("DRY RUN: six validated assets; no upload")
        return
    settings=env_file(a.env_file)
    key=settings["ROBLOX_OPEN_CLOUD_API_KEY"]
    creator=settings["ROBLOX_CREATOR_ID"]
    kind=settings["ROBLOX_CREATOR_TYPE"]
    if not key or not creator.isdecimal() or kind not in ("user","group"):
        raise ValueError("Invalid creator configuration")
    path=a.package/"upload_registry.json"
    state=json.loads(path.read_text()) if path.exists() else {"creator":creator,"creator_type":kind,"assets":{}}
    if state["creator"]!=creator or state["creator_type"]!=kind:
        raise ValueError("Registry creator mismatch")
    for row in rows:
        name=row["asset_name"]
        entry=state["assets"].get(name)
        if entry and entry["sha256"]!=row["sha256"]:
            raise ValueError(name+": source changed; manual reconciliation required")
        if entry and entry.get("asset_id"):
            print(name+": already uploaded "+str(entry["asset_id"]))
            continue
        if entry is None:
            entry={"sha256":row["sha256"],"status":"submission_pending"}
            state["assets"][name]=entry
            save(path,state)
            metadata={"assetType":"Model","displayName":"IRON YARD V2 "+name.removeprefix("iy_v2_").title(),"description":"Original industrial modular prop for IRON YARD.","creationContext":{"creator":{"userId" if kind=="user" else "groupId":creator}}}
            data,ctype=multipart({"request":json.dumps(metadata)},row["file"],(a.package/row["file"]).read_bytes())
            operation=api_request(API+"/assets",key,data,ctype)
            entry["operation"]=operation
            save(path,state)
        else:
            operation=entry.get("operation")
            if not operation:
                raise RuntimeError(name+": uncertain submission; reconcile manually to avoid duplicate")
        opid=operation.get("operationId") or operation.get("path") or operation.get("name")
        for _ in range(24):
            if operation.get("done"): break
            if not opid: raise RuntimeError(name+": missing operation identifier")
            time.sleep(5)
            operation=api_request(API+"/operations/"+str(opid).split("/")[-1],key)
            entry["operation"]=operation
            save(path,state)
        if not operation.get("done"):
            raise RuntimeError(name+": operation pending; rerun to resume")
        if operation.get("error"):
            raise RuntimeError(name+": upload rejected; inspect registry")
        response=operation.get("response",{})
        asset_id=str(response.get("assetId",""))
        if not asset_id.isdecimal():
            raise RuntimeError(name+": missing asset ID; inspect registry")
        entry.update(asset_id=asset_id,status="uploaded_not_verified")
        save(path,state)
        print(name+": uploaded "+asset_id)
    print("UPLOAD_COMPLETE: 6 assets; game unchanged")
if __name__=="__main__": main()
