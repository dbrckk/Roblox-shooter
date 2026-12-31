"""Generate if needed, validate, upload, verify and export. Never publish game."""
import argparse
import subprocess
import sys
from pathlib import Path

def main():
    p=argparse.ArgumentParser()
    p.add_argument("--package",type=Path,required=True)
    p.add_argument("--env-file",type=Path,default=Path("/etc/iron-yard/roblox.env"))
    p.add_argument("--upload",action="store_true")
    a=p.parse_args()
    root=Path(__file__).resolve().parent
    package=a.package.resolve()
    def run(script,*args):
        subprocess.run([sys.executable,str(root/script),*map(str,args)],check=True,timeout=1800)
    if not package.exists():
        run("run_industrial_pack.py","--output",package)
    run("validate_industrial_pack.py",package)
    if not a.upload:
        print("LOCAL_VALIDATED: no network writes")
        return
    run("upload_industrial_pack.py","--package",package,"--env-file",a.env_file,"--upload")
    run("verify_industrial_pack.py","--package",package,"--env-file",a.env_file)
    output=package/"IndustrialAssetRegistry.luau"
    run("export_industrial_registry.py","--package",package,"--output",output)
    print("V2_READY: "+str(output)+"; game unchanged")
if __name__=="__main__": main()
