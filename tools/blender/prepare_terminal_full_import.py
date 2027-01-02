"""Generate calibrated import files and a complete inventory without publishing."""
import argparse
import hashlib
import json
from pathlib import Path

from prepare_terminal_enemy_import import NAMES, OBJECTIVES, PARTS, STATIONS, prepare
from validate_terminal_hangar import LIMITS
from validate_terminal_racks import SLOTS
from validate_terminal_crossings import PARTS as CROSSINGS

BASE_GROUPS={
    **{kind:(filename,"enemy",PARTS) for kind,filename in NAMES.items()},
    **{kind:(filename,"objective",{"BODY","LENS"}) for kind,filename in (OBJECTIVES|STATIONS).items()},
}
NEW_GROUPS={
    **{f"CROSSING_{part.upper().replace('-','_')}":(f"TZ-crossing-{part}-v1.glb",{"MESH"})
       for part in CROSSINGS},
    **{f"HANGAR_{part.upper().replace('-','_')}":(f"TZ-hangar-{part}-v1.glb",{"MESH"})
       for part in LIMITS},
    "OPERATOR":("TZ-operator-v1.glb",PARTS),
    "VIEW":("TZ-view-arms-v1.glb",{"LEFT","RIGHT"}),
    **{k:(f"TZ-{k.lower()}-v1.glb",{"BODY","LENS"}) for k in ("COIL","FROST","MEDIC")},
    **{f"{prefix}_{name.upper().replace('-','_')}_{lod.upper()}":
       (f"TZ-{prefix.lower()}-{name}-{lod}-v1.glb",{"MESH"})
       for prefix,names in (("START",("arc","veille","balise-main")),("RACK",SLOTS))
       for name in names for lod in ("near","far")},
}


def main():
    parser=argparse.ArgumentParser()
    parser.add_argument("--source",type=Path,required=True)
    parser.add_argument("--out",type=Path,required=True)
    args=parser.parse_args()
    args.out.mkdir(parents=True,exist_ok=True)
    rows=[]
    groups=BASE_GROUPS|{k:(n,"visual",p) for k,(n,p) in NEW_GROUPS.items()}
    for kind,(name,installer,parts) in sorted(groups.items()):
        raw=(args.source/name).read_bytes()
        if parts=={"MESH"}:
            # One node authored under TZ_<kind>; retain that node and mesh name.
            calibrated=prepare(raw,kind,{""})
        else:
            calibrated=prepare(raw,kind,parts)
        file=f"TZ-{kind}-STUDIO.glb"
        (args.out/file).write_bytes(calibrated)
        rows.append(dict(kind=kind,installer=installer,file=file,original=name,
                         source_sha256=hashlib.sha256(raw).hexdigest(),
                         studio_sha256=hashlib.sha256(calibrated).hexdigest()))
    (args.out/"CALIBRATION.json").write_text(json.dumps(rows,indent=2)+"\n")
    installer=Path(__file__).with_name("install_terminal_studio.luau")
    (args.out/"INSTALLER.luau").write_bytes(installer.read_bytes())
    print(f"PASS: {len(rows)} calibrated Terminal Zero import files")


if __name__=="__main__":
    main()
