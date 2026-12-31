"""Generate and validate the industrial pack before exposing output."""
import argparse
import subprocess
import tempfile
import sys
from pathlib import Path

def main():
    p=argparse.ArgumentParser()
    p.add_argument("--output",required=True,type=Path)
    p.add_argument("--blender",default="blender")
    a=p.parse_args()
    target=a.output.resolve()
    if target.exists():
        p.error("Output must not exist; preserve previous validated packs")
    target.parent.mkdir(parents=True,exist_ok=True)
    scripts=Path(__file__).resolve().parent
    with tempfile.TemporaryDirectory(prefix=".iy-pack-",dir=target.parent) as tmp:
        stage=Path(tmp)/"pack"
        subprocess.run([a.blender,"-b","--factory-startup","--python-exit-code","1","--python",str(scripts/"generate_industrial_pack.py"),"--","--output-dir",str(stage)],check=True,timeout=600)
        subprocess.run([sys.executable,str(scripts/"validate_industrial_pack.py"),str(stage)],check=True,timeout=60)
        if target.exists():
            raise FileExistsError(target)
        stage.rename(target)
    print("VALIDATED_PACK="+str(target))
if __name__=="__main__":
    main()
