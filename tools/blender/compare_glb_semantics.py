#!/usr/bin/env python3
"""Compare decoded GLB mesh attributes and PBR materials, ignoring exporter metadata.

Checks geometry, indices, node transforms, material properties and texture bytes.
No third-party packages, network access or credentials.
"""
import argparse
import hashlib
import json
from pathlib import Path
import struct
import sys

COMPONENTS = {5120: ("b", 1), 5121: ("B", 1), 5122: ("h", 2),
              5123: ("H", 2), 5125: ("I", 4), 5126: ("f", 4)}
COUNTS = {"SCALAR": 1, "VEC2": 2, "VEC3": 3, "VEC4": 4,
          "MAT2": 4, "MAT3": 9, "MAT4": 16}

def read_glb(path):
    raw = Path(path).read_bytes()
    if len(raw) < 20 or struct.unpack_from("<4sII", raw) != (b"glTF", 2, len(raw)):
        raise ValueError("invalid GLB header")
    chunks, offset = [], 12
    while offset < len(raw):
        if offset + 8 > len(raw):
            raise ValueError("truncated chunk")
        size, kind = struct.unpack_from("<I4s", raw, offset)
        offset += 8
        if size % 4 or offset + size > len(raw):
            raise ValueError("invalid chunk alignment/length")
        chunks.append((kind, raw[offset:offset + size]))
        offset += size
    if not chunks or chunks[0][0] != b"JSON":
        raise ValueError("missing JSON chunk")
    gltf = json.loads(chunks[0][1])
    binary = next((data for kind, data in chunks if kind == b"BIN\x00"), b"")
    return gltf, binary

def accessor_values(gltf, binary, index):
    accessor = gltf["accessors"][index]
    if "sparse" in accessor:
        raise ValueError("sparse accessors require separate review")
    if "bufferView" not in accessor:
        raise ValueError("unbacked accessor")
    view = gltf["bufferViews"][accessor["bufferView"]]
    if view.get("buffer", 0) != 0:
        raise ValueError("external buffer unsupported")
    code, size = COMPONENTS[accessor["componentType"]]
    count = COUNTS[accessor["type"]]
    element_size = size * count
    stride = view.get("byteStride", element_size)
    if stride < element_size:
        raise ValueError("invalid stride")
    start = view.get("byteOffset", 0) + accessor.get("byteOffset", 0)
    view_end = view.get("byteOffset", 0) + view["byteLength"]
    result = []
    for i in range(accessor["count"]):
        pos = start + i * stride
        if pos + element_size > view_end or pos + element_size > len(binary):
            raise ValueError("accessor exceeds buffer view")
        values = struct.unpack_from("<" + code * count, binary, pos)
        result.append(values)
    return {"componentType": accessor["componentType"], "type": accessor["type"],
            "normalized": accessor.get("normalized", False), "values": result}

def texture_digest(gltf, binary, texture_index):
    texture = gltf["textures"][texture_index]
    image = gltf["images"][texture["source"]]
    if "bufferView" not in image:
        raise ValueError("external image requires separate review")
    view = gltf["bufferViews"][image["bufferView"]]
    start = view.get("byteOffset", 0)
    end = start + view["byteLength"]
    if view.get("buffer", 0) != 0 or end > len(binary):
        raise ValueError("invalid embedded image")
    return {"mimeType": image.get("mimeType"),
            "sha256": hashlib.sha256(binary[start:end]).hexdigest(),
            "sampler": gltf.get("samplers", [])[texture["sampler"]]
            if "sampler" in texture else None}

def material_record(gltf, binary, material):
    record = dict(material)
    record.pop("name", None)
    def replace_textures(value):
        if isinstance(value, dict):
            return {k: (texture_digest(gltf, binary, v) if k == "index" and False
                        else replace_textures(v)) for k, v in value.items()}
        if isinstance(value, list):
            return [replace_textures(v) for v in value]
        return value
    record = replace_textures(record)
    for field in ("normalTexture", "occlusionTexture", "emissiveTexture"):
        if field in record:
            record[field]["image"] = texture_digest(gltf, binary, record[field].pop("index"))
    pbr = record.get("pbrMetallicRoughness", {})
    for field in ("baseColorTexture", "metallicRoughnessTexture"):
        if field in pbr:
            pbr[field]["image"] = texture_digest(gltf, binary, pbr[field].pop("index"))
    return record

def fingerprint(path):
    gltf, binary = read_glb(path)
    meshes = []
    for mesh in gltf.get("meshes", []):
        primitives = []
        for primitive in mesh.get("primitives", []):
            primitives.append({
                "mode": primitive.get("mode", 4),
                "material": primitive.get("material"),
                "attributes": {key: accessor_values(gltf, binary, value)
                               for key, value in sorted(primitive["attributes"].items())},
                "indices": accessor_values(gltf, binary, primitive["indices"])
                if "indices" in primitive else None,
                "targets": [{key: accessor_values(gltf, binary, value)
                             for key, value in sorted(target.items())}
                            for target in primitive.get("targets", [])]})
        meshes.append({"primitives": primitives, "weights": mesh.get("weights")})
    nodes = [{key: value for key, value in node.items() if key != "name"}
             for node in gltf.get("nodes", [])]
    materials = [material_record(gltf, binary, material)
                 for material in gltf.get("materials", [])]
    semantic = {"meshes": meshes, "nodes": nodes, "materials": materials,
                "scenes": gltf.get("scenes", []), "scene": gltf.get("scene")}
    canonical = json.dumps(semantic, sort_keys=True, separators=(",", ":"), allow_nan=False).encode()
    return {"path": str(path), "sha256": hashlib.sha256(canonical).hexdigest(),
            "mesh_count": len(meshes), "material_count": len(materials),
            "node_count": len(nodes)}

def main():
    parser = argparse.ArgumentParser()
    parser.add_argument("glb", nargs=2)
    args = parser.parse_args()
    results = [fingerprint(p) for p in args.glb]
    equal = results[0]["sha256"] == results[1]["sha256"]
    print(json.dumps({"semantic_matches": equal, "files": results}, sort_keys=True))
    if not equal:
        sys.exit(2)

if __name__ == "__main__":
    try:
        main()
    except (OSError, ValueError, KeyError, IndexError, struct.error, TypeError) as exc:
        print("SEMANTIC_COMPARE_FAILED: " + str(exc), file=sys.stderr)
        sys.exit(1)
