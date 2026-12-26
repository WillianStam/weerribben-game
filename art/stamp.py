"""After every export: puts the fingerprints of the big files in docs/index.html, so a phone fetches only what changed."""
import hashlib, json, os
D = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "docs"); f = os.path.join(D, "index.html")
p = lambda n: hashlib.sha256(open(os.path.join(D, n), "rb").read()).hexdigest()[:12]
files = ["index.wasm", "index.pck"] + [f"{q}/{n}" for q in ("giethoorn", "beulaker", "zwartsluis", "kalenberg") for n in sorted(os.listdir(os.path.join(D, q)))]
open(os.path.join(D, "sw.js"), "w", encoding="utf8", newline="\n").write(open(os.path.join(D, "..", "game", "sw.js"), encoding="utf8").read())
s = open(f, encoding="utf8").read(); assert "{/*PRINTS*/}" in s and "/*JS*/" in s
s = s.replace("{/*PRINTS*/}", json.dumps({n: p(n) for n in files})).replace("/*JS*/", p("index.js")); open(f, "w", encoding="utf8", newline="\n").write(s); print("gestempeld", len(files))
