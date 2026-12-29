"""Lets the triangles of village.bin (and of the garden plants and the people on the bank) share their corners, and packs the file with zstd.
The game then works out about half as many corners in every picture, and nothing looks different. The last step after village.py and
kerk.py, with the python of Blender:  <blender>/python/bin/python mapdata/bundel.py [terug]
Layout: per mesh the corners (place, normal, uv, colour as floats), then three whole numbers per triangle. In the json a mesh gets a
fifth number: how many of those. With "terug" the files go back to three corners per triangle, as kerk.py wants them."""
import json, os, sys, zlib
import numpy as np, zstandard
G = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "game"); BACK = "terug" in sys.argv
FILES = [(p, "village") for p in ("map", "giethoorn", "beulaker", "zwartsluis", "kalenberg")] + [("figures", "garden"), ("figures", "tourists")]
PARTS = ((3, 0), (3, 12), (2, 24), (4, 32))
for folder, name in FILES:
    f, hf = os.path.join(G, folder, name + ".bin"), os.path.join(G, folder, name + ".json")
    if not os.path.exists(f): continue
    j = json.load(open(hf, encoding="utf8")); b = open(f, "rb").read()
    raw = zstandard.ZstdDecompressor().decompress(b, max_output_size=j["size"]) if b[:4] == b"\x28\xb5\x2f\xfd" else zlib.decompress(b)
    if (len(j["meshes"][0]) > 4) != BACK: print(folder, name, "al gedaan"); continue
    at, out, was, now = 0, [], 0, 0
    for h in j["meshes"]:
        n = h[3]; a = np.hstack([np.frombuffer(raw, "<f4", n * w, at + s * n).reshape(-1, w) for w, s in PARTS]); at += n * 48
        if BACK: ix = np.frombuffer(raw, "<u4", h.pop(), at); at += len(ix) * 4; a = a[ix]; h[3] = len(a); out += [a[:, s // 4:s // 4 + w].astype("<f4").tobytes() for w, s in PARTS]; continue
        # Alike to the last bit, and kept in the order in which they are first used.
        key = np.ascontiguousarray(a).view(np.dtype((np.void, 48))).reshape(-1); _, first, ix = np.unique(key, return_index=True, return_inverse=True) if n else (0, np.zeros(0, int), np.zeros(0, int))
        order = np.argsort(first); rank = np.empty(len(order), np.uint32); rank[order] = np.arange(len(order), dtype=np.uint32); ix = rank[ix.reshape(-1)]; u = a[first[order]]
        assert np.array_equal(u[ix], a) or np.isnan(a).any(); out += [u[:, s // 4:s // 4 + w].astype("<f4").tobytes() for w, s in PARTS] + [ix.astype("<u4").tobytes()]; h[3] = len(u); h.append(int(n)); was += n; now += len(u)
    assert at == len(raw); blob = b"".join(out); j["size"] = len(blob); par = zstandard.ZstdCompressionParameters.from_level(22, window_log=26, enable_ldm=True)
    new = zstandard.ZstdCompressor(compression_params=par).compress(blob); open(f, "wb").write(new); json.dump(j, open(hf, "w", encoding="utf8"), separators=(",", ":"), ensure_ascii=False)
    print(folder, name, was, "->", now, "hoekpunten; %.1f -> %.1f MB uitgepakt, %d -> %d op schijf" % (len(raw) / 1e6, len(blob) / 1e6, len(b), len(new)))
