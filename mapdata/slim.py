"""Packs village.bin of every place smaller (zstd, about a third less than deflate). Needs the zstandard module, which comes with Blender:
"<blender>/python/bin/python" mapdata/slim.py      after every run of village.py"""
import os, zlib
import zstandard
GAME = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "game")
for d in ("map", "giethoorn", "beulaker", "zwartsluis", "kalenberg"):
    f = os.path.join(GAME, d, "village.bin")
    if not os.path.exists(f): continue
    b = open(f, "rb").read()
    if b[:4] == b"\x28\xb5\x2f\xfd": print(d, "al klein"); continue
    p = zstandard.ZstdCompressionParameters.from_level(22, window_log=26, enable_ldm=True)
    out = zstandard.ZstdCompressor(compression_params=p).compress(zlib.decompress(b)); open(f, "wb").write(out); print(d, len(b), "->", len(out))
