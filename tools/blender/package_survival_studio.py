"""Assemble the Roblox Studio place and its six verified industrial GLBs.

python tools/blender/package_survival_studio.py --place IronYard.rbxlx \
    --fitted FITTED --pallets PALLETS --place-revision SHA --asset-revision SHA \
    --out IRON-YARD-Survie-Studio.zip
No Roblox upload, publication or credentials.
"""
import argparse
import hashlib
import json
from pathlib import Path
import re
from zipfile import ZIP_DEFLATED, ZipFile, ZipInfo

from check_industrial_fit import TARGETS, inspect
from validate_textured_pack_v3 import validate


README = """IRON YARD | SURVIE AU TERMINAL
Kit Roblox Studio : une place compilée et six modèles Blender.

1. Décompresser le ZIP et ouvrir IRON-YARD-Survie.rbxlx dans Roblox Studio.
   Ne pas publier la place. Vérifier déjà le lancement d'une partie locale.
2. Dans une copie locale, importer les six GLB du dossier Modeles. Mettre
   les MeshParts ou Models, nommés comme les fichiers sans leur extension,
   dans ServerStorage > IRON_YARD_FittedInputs (un Folder à créer).
3. Relancer la partie locale. Workspace > Attributes :
   IYFittedVisualState = ACTIVE indique que les décors importés sont utilisés.
   NATIVE_FALLBACK veille à conserver l'ancien décor si le lot n'est pas prêt.

Les GLB sont joints séparément : la place n'embarque pas d'identifiants V3
et ouvre d'abord avec le décor natif. Aucun des fichiers n'a été publié.

À contrôler dans Studio :
- Solo : enchaîner les premières vagues et atteindre la première extraction.
- À deux clients : vérifier le sauvetage et l'absence de dégâts alliés.
- Après import : vérifier les volumes, la lisibilité et le rendu sur mobile.

Les empreintes SHA-256 et les versions source sont dans manifest.json.
"""


def checked_revision(value):
    if not re.fullmatch(r"[a-f0-9]{40}", value):
        raise argparse.ArgumentTypeError("A full 40-character Git commit SHA is required")
    return value


def digest(data):
    return hashlib.sha256(data).hexdigest()


def write_file(archive, name, data):
    entry = ZipInfo(name, (2027, 1, 1, 0, 0, 0))
    entry.compress_type = ZIP_DEFLATED
    entry.external_attr = 0o644 << 16
    archive.writestr(entry, data)


def package(args):
    validate(args.fitted, fitted=True)
    validate(args.pallets, pallets=True)
    for slot, target in TARGETS.items():
        path = args.fitted / f"iy_v3_fitted_{slot}.glb"
        if not inspect(path, target)["passes"]:
            raise ValueError(f"{path.name}: fit or pivot mismatch")
    place = args.place.read_bytes()
    if args.place.suffix.lower() != ".rbxlx" or b"<roblox" not in place[:1024]:
        raise ValueError("Expected a Rojo .rbxlx place")
    if any((b">" + name + b"</string>") not in place for name in
           (b"SurvivalService", b"SurvivalRescue", b"SurvivalFittedArt")):
        raise ValueError("Place does not contain the survival service and V3 loader")
    files = {"LIRE-MOI.txt": README.encode("utf-8"), "IRON-YARD-Survie.rbxlx": place}
    for path in (args.fitted / "fit-catalog.json", args.pallets / "pallet-catalog.json"):
        files[f"Controle/{path.name}"] = path.read_bytes()
        for row in json.loads(files[f"Controle/{path.name}"]).values():
            name = row["file"]
            model = (path.parent / name).read_bytes()
            if digest(model) != row["sha256"] or len(model) != row["size_bytes"]:
                raise ValueError(f"{name}: file changed after validation")
            files[f"Modeles/{name}"] = model
    if sum(name.endswith(".glb") for name in files) != 6:
        raise ValueError("Expected six distinct GLBs")
    manifest = {
        "schema_version": 1, "place_revision": args.place_revision,
        "asset_revision": args.asset_revision, "roblox_uploaded": False,
        "place_embeds_v3": False,
        "files": {name: {"sha256": digest(data), "bytes": len(data)}
                  for name,data in sorted(files.items())},
    }
    files["manifest.json"] = (json.dumps(manifest, indent=2)+"\n").encode()
    with ZipFile(args.out, "x") as archive:
        for name,data in sorted(files.items()):
            write_file(archive,name,data)
    print(f"Studio bundle: {args.out} ({len(files)} entries, 6 verified GLBs)")


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--place", type=Path, required=True)
    parser.add_argument("--fitted", type=Path, required=True)
    parser.add_argument("--pallets", type=Path, required=True)
    parser.add_argument("--place-revision", type=checked_revision, required=True)
    parser.add_argument("--asset-revision", type=checked_revision, required=True)
    parser.add_argument("--out", type=Path, required=True)
    package(parser.parse_args())


if __name__ == "__main__":
    main()
