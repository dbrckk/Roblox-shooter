"""Read-only Open Cloud verification of uploaded V2 models."""
import argparse
import json
from pathlib import Path
from upload_iron_yard_glb import API, api_request, env_file
from validate_industrial_pack import validate

def main():
    p=argparse.ArgumentParser()
    p.add_argument("--package",type=Path,required=True)
    p.add_argument("--env-file",type=Path,default=Path("/etc/iron-yard/roblox.env"))
    a=p.parse_args()
    validate(a.package)
    settings=env_file(a.env_file)
    registry=json.loads((a.package/"upload_registry.json").read_text())
    creator=settings["ROBLOX_CREATOR_ID"]
    kind=settings["ROBLOX_CREATOR_TYPE"]
    if registry["creator"]!=creator or registry["creator_type"]!=kind:
        raise ValueError("Creator mismatch")
    rows=json.loads((a.package/"catalog.json").read_text())["assets"]
    results=[]
    for row in rows:
        name=row["asset_name"]
        entry=registry["assets"][name]
        aid=str(entry["asset_id"])
        if not aid.isdecimal() or entry["sha256"]!=row["sha256"]:
            raise ValueError(name+": invalid registry")
        asset=api_request(API+"/assets/"+aid,settings["ROBLOX_OPEN_CLOUD_API_KEY"])
        owner=asset.get("creationContext",{}).get("creator",{})
        owner_id=str(owner.get("userId" if kind=="user" else "groupId",""))
        moderation=asset.get("moderationResult",{}).get("moderationState",asset.get("moderationState"))
        checks={"id":str(asset.get("assetId",""))==aid,"type":asset.get("assetType")=="Model","owner":owner_id==creator,"active":asset.get("state")=="Active","approved":moderation=="Approved","published":asset.get("isPublished") is True}
        results.append({"name":name,"asset_id":aid,"sha256":row["sha256"],"checks":checks,"ready":all(checks.values())})
        print(name+": "+("READY" if all(checks.values()) else "NOT READY")+" "+aid)
    report={"schema_version":1,"assets":results,"ready":all(r["ready"] for r in results)}
    path=a.package/"verified_registry.json"
    tmp=path.with_suffix(".tmp")
    tmp.write_text(json.dumps(report,indent=2)+"\n")
    tmp.replace(path)
    print(json.dumps(report,indent=2))
    if not report["ready"]: raise SystemExit(2)
    print("CLOUD_VERIFIED: 6 assets")
if __name__=="__main__": main()
