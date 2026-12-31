#!/usr/bin/env python3
"""Compare GLB vertex attributes and indices with explicit numerical tolerances.

Exit 0 only when all compared data agree within tolerance. Does not publish assets.
"""
import argparse
import importlib.util
import json
from pathlib import Path
import sys

HERE = Path(__file__).resolve().parent
spec = importlib.util.spec_from_file_location("iy_compare", HERE / "compare_glb_semantics.py")
mod = importlib.util.module_from_spec(spec)
spec.loader.exec_module(mod)

def compare(a, b, tolerance):
    ga, ba = mod.read_glb(a)
    gb, bb = mod.read_glb(b)
    if len(ga.get("meshes", [])) != len(gb.get("meshes", [])):
        raise ValueError("mesh counts differ")
    report = {}
    ok = True
    for mi, (ma, mb) in enumerate(zip(ga["meshes"], gb["meshes"])):
        pa, pb = ma.get("primitives", []), mb.get("primitives", [])
        if len(pa) != len(pb):
            raise ValueError("primitive counts differ")
        for pi, (xa, xb) in enumerate(zip(pa, pb)):
            if xa.get("material") != xb.get("material") or xa.get("mode", 4) != xb.get("mode", 4):
                raise ValueError("primitive material or mode differs")
            if set(xa.get("attributes", {})) != set(xb.get("attributes", {})):
                raise ValueError("attribute sets differ")
            attributes = list(sorted(xa["attributes"])) + (["INDICES"] if "indices" in xa or "indices" in xb else [])
            for attr in attributes:
                if attr == "INDICES":
                    if "indices" not in xa or "indices" not in xb:
                        raise ValueError("index presence differs")
                    ia, ib = xa["indices"], xb["indices"]
                else:
                    ia, ib = xa["attributes"][attr], xb["attributes"][attr]
                va = mod.accessor_values(ga, ba, ia)
                vb = mod.accessor_values(gb, bb, ib)
                if (va["componentType"], va["type"], va["normalized"]) != (vb["componentType"], vb["type"], vb["normalized"]):
                    raise ValueError("attribute encoding differs")
                if len(va["values"]) != len(vb["values"]):
                    raise ValueError("attribute count differs")
                max_delta, changed, first = 0.0, 0, None
                for index, (row_a, row_b) in enumerate(zip(va["values"], vb["values"])):
                    delta = max(abs(float(x)-float(y)) for x, y in zip(row_a, row_b))
                    if delta:
                        changed += 1
                        max_delta = max(max_delta, delta)
                        if first is None:
                            first = index
                allowed = 0 if attr == "INDICES" or va["componentType"] != 5126 else tolerance
                passed = max_delta <= allowed
                ok &= passed
                report[f"mesh_{mi}/primitive_{pi}/{attr}"] = {
                    "changed_elements": changed, "max_abs_delta": max_delta,
                    "first_changed_element": first, "tolerance": allowed, "pass": passed}
    return ok, report

def main():
    parser = argparse.ArgumentParser()
    parser.add_argument("first")
    parser.add_argument("second")
    parser.add_argument("--tolerance", type=float, default=1e-5)
    args = parser.parse_args()
    if not (0 <= args.tolerance <= 0.001):
        parser.error("tolerance must be between 0 and 0.001")
    ok, results = compare(args.first, args.second, args.tolerance)
    print(json.dumps({"attribute_comparison_pass": ok,
                      "differences": {k:v for k,v in results.items() if v["changed_elements"]},
                      "attributes_checked": len(results)}, indent=2, sort_keys=True))
    sys.exit(0 if ok else 2)

if __name__ == "__main__":
    try:
        main()
    except (ValueError, KeyError, OSError, TypeError, IndexError) as error:
        print("ATTRIBUTE_DIAGNOSTIC_FAILED: " + str(error), file=sys.stderr)
        sys.exit(1)
