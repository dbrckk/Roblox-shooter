"""Build the reproducible local Studio install kit; no Roblox or network access."""
import argparse
import hashlib
import json
import re
import tempfile
from pathlib import Path
from zipfile import ZIP_DEFLATED, ZipFile, ZipInfo

from prepare_terminal_full_import import BASE_GROUPS, NEW_GROUPS
from prepare_terminal_enemy_import import parse, prepare


def sha(raw):
    return hashlib.sha256(raw).hexdigest()


def write_zip(path, files):
    index={name:{"sha256":sha(raw),"bytes":len(raw)} for name,raw in sorted(files.items())}
    files={**files,"SHA256.json":(json.dumps(index,indent=2)+"\n").encode()}
    path.parent.mkdir(parents=True,exist_ok=True)
    with tempfile.NamedTemporaryFile(dir=path.parent,delete=False) as tmp:
        pending=Path(tmp.name)
    try:
        with ZipFile(pending,"w",compression=ZIP_DEFLATED) as z:
            for name,raw in sorted(files.items()):
                entry=ZipInfo(name,(2027,1,1,0,0,0))
                entry.external_attr=0o644<<16
                entry.compress_type=ZIP_DEFLATED
                z.writestr(entry,raw)
        with ZipFile(pending) as z:
            if z.testzip() is not None or len(z.namelist())!=len(files):
                raise ValueError("Invalid archive")
            if any(sha(z.read(name))!=row["sha256"] for name,row in index.items()):
                raise ValueError("Checksum mismatch in archive")
        pending.replace(path)
    finally:
        pending.unlink(missing_ok=True)


def studio(args):
    groups=BASE_GROUPS|{k:(n,"visual",p) for k,(n,p) in NEW_GROUPS.items()}
    files={}
    rows=[]
    for kind,(name,installer,parts) in sorted(groups.items()):
        source=(args.source/name).read_bytes()
        calibrated=prepare(source,kind,{""} if parts=={"MESH"} else parts)
        doc,_=parse(calibrated)
        nodes={n["name"] for n in doc["nodes"]}
        if not {"TZ_CAL_O","TZ_CAL_X","TZ_CAL_Y","TZ_CAL_Z"}.issubset(nodes):
            raise ValueError(f"{kind}: missing calibration markers")
        dest=f"TZ-{kind}-STUDIO.glb"
        files["Modeles/"+dest]=calibrated
        rows.append(dict(kind=kind,installer=installer,file=dest,original=name,
                         source_sha256=sha(source),studio_sha256=sha(calibrated)))
    if len(rows)!=46:
        raise ValueError("Unexpected count of installable Terminal Zero models")
    rbxlx=args.place.read_bytes()
    if b"<roblox" not in rbxlx[:1024] or any(b">"+name+b"</string>" not in rbxlx for name in
          (b"SurvivalBatchInstall",b"SurvivalVisualInstaller",b"SurvivalStructureArt",
           b"SurvivalEnemyArtInstaller",b"SurvivalObjectiveInstaller",b"SurvivalFittedArt",b"SurvivalYardSkin")):
        raise ValueError("Studio place lacks required importers")
    files["Terminal-Zero-Studio.rbxlx"]=rbxlx
    project=Path(__file__).resolve().parents[2]
    files["INSTALLER.luau"]=(project/"tools/blender/install_terminal_studio.luau").read_bytes()
    files["GUIDE.md"]=(project/"docs/TERMINAL_ZERO_VALIDATION_STUDIO.md").read_bytes()
    files["CALIBRATION.json"]=(json.dumps(rows,indent=2)+"\n").encode()
    files["REVISION.txt"]=(args.revision+"\nPlace Rojo compilée ; aucun mesh déjà importé.\n").encode()
    write_zip(args.out,files)
    print(f"PASS: ZIP Studio, {len(rows)} modèles, révision {args.revision}")


def freight(args):
    files={}
    expected={"iy_v3_fitted_short.glb","iy_v3_fitted_medium.glb","iy_v3_fitted_tall.glb",
              "iy_v3_fitted_crate.glb","iy_v3_fitted_wrapped_freight.glb","iy_v3_fitted_steel_cage.glb"}
    for folder,catalog in ((args.fitted,"fit-catalog.json"),(args.pallets,"pallet-catalog.json")):
        for row in json.loads((folder/catalog).read_text()).values():
            name=row["file"]
            if name not in expected:
                raise ValueError(f"Unexpected or duplicate freight: {name}")
            expected.remove(name)
            raw=(folder/name).read_bytes()
            if sha(raw)!=row["sha256"] or len(raw)!=row["size_bytes"]:
                raise ValueError(f"Freight changed after validation: {name}")
            files["Modeles/"+name]=raw
    if expected:
        raise ValueError(f"Missing freight: {', '.join(sorted(expected))}")
    files["GUIDE.txt"]=("Ouvrir la place du Kit Montage Studio courant. Importer les six GLB du dossier "
                        "Modeles dans ServerStorage.IRON_YARD_FittedInputs, avec les noms de fichier sans "
                        "extension. Ne pas publier.\n").encode()
    files["REVISION.txt"]=(args.revision+"\n").encode()
    write_zip(args.out,files)
    print(f"PASS: ZIP fret, 6 modèles, révision {args.revision}")


def main():
    parser=argparse.ArgumentParser()
    modes=parser.add_subparsers(dest="mode",required=True)
    for name in ("studio","freight"):
        mode=modes.add_parser(name)
        mode.add_argument("--out",type=Path,required=True)
        mode.add_argument("--revision",required=True)
        for option in (("source","place") if name=="studio" else ("fitted","pallets")):
            mode.add_argument("--"+option,type=Path,required=True)
    args=parser.parse_args()
    if not re.fullmatch(r"[a-f0-9]{40}",args.revision):
        parser.error("--revision doit être le SHA Git complet")
    (studio if args.mode=="studio" else freight)(args)


if __name__=="__main__":
    main()
