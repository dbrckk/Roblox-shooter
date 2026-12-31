"""Export verified cloud IDs as a Luau module, without publishing."""
import argparse
import json
from pathlib import Path
from validate_industrial_pack import validate

def main():
    p=argparse.ArgumentParser()
    p.add_argument("--package",type=Path,required=True)
    p.add_argument("--output",type=Path,required=True)
    a=p.parse_args()
    validate(a.package)
    catalog=json.loads((a.package/"catalog.json").read_text())["assets"]
    report=json.loads((a.package/"verified_registry.json").read_text())
    upload=json.loads((a.package/"upload_registry.json").read_text())
    if report.get("ready") is not True or report.get("schema_version")!=1:
        raise ValueError("Cloud verification incomplete")
    rows=report["assets"]
    by_name={r["name"]:r for r in rows}
    if len(rows)!=6 or len(by_name)!=6:
        raise ValueError("Expected six distinct verified assets")
    lines=["-- Generated from verified IRON YARD V2 registry. Do not edit.","return table.freeze({"]
    ids=set()
    for item in catalog:
        name=item["asset_name"]
        row=by_name[name]
        aid=str(row["asset_id"])
        checks=row["checks"]
        if row.get("ready") is not True or any(checks.get(k) is not True for k in ("id","type","owner","active","approved","published")):
            raise ValueError(name+": cloud checks incomplete")
        if row["sha256"]!=item["sha256"] or str(upload["assets"][name]["asset_id"])!=aid or upload["assets"][name]["sha256"]!=item["sha256"]:
            raise ValueError(name+": provenance mismatch")
        if not aid.isascii() or not aid.isdecimal() or not 0<int(aid)<2**53 or aid in ids:
            raise ValueError(name+": invalid or duplicate asset ID")
        ids.add(aid)
        lines.append(f'    {name} = table.freeze({{ assetId = {int(aid)}, visualOnly = true }}),')
    lines.append("})")
    a.output.parent.mkdir(parents=True,exist_ok=True)
    tmp=a.output.with_suffix(".tmp")
    tmp.write_text("\n".join(lines)+"\n")
    tmp.replace(a.output)
    print("REGISTRY_EXPORTED: 6 assets")
if __name__=="__main__": main()
