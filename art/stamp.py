"""After every export: cuts the game into pieces and puts the fingerprints of all big files in docs/index.html, so a phone
fetches only what changed."""
import hashlib, json, os, re, subprocess
import knip
D = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "docs"); f = os.path.join(D, "index.html")
h = lambda d: hashlib.sha256(d).hexdigest()[:12]
p = lambda n: h(open(os.path.join(D, n), "rb").read())
# The pieces are named after what is in them. Those of the page that is online now stay one time longer: somebody may just be loading it.
os.makedirs(os.path.join(D, "stuk"), exist_ok=True); whole = open(os.path.join(D, "index.pck"), "rb").read(); parts = knip.cut(whole); names = [f"stuk/{h(q)}.bin" for q in parts]
assert b"".join(parts) == whole
for n, q in zip(names, parts): open(os.path.join(D, n), "wb").write(q)
old = subprocess.run(["git", "show", "HEAD:docs/index.html"], cwd=D, capture_output=True).stdout.decode("utf8", "ignore"); stay = set(names) | set(re.findall(r"stuk/[0-9a-f]{12}\.bin", old))
for n in os.listdir(os.path.join(D, "stuk")):
    if "stuk/" + n not in stay: os.remove(os.path.join(D, "stuk", n))
os.replace(os.path.join(D, "index.pck"), os.path.join(D, "..", "blender", "preview", "index.pck"))
files = ["index.wasm"] + sorted(set(names)) + [f"{q}/{n}" for q in ("giethoorn", "beulaker", "zwartsluis", "kalenberg") for n in sorted(os.listdir(os.path.join(D, q)))]
open(os.path.join(D, "sw.js"), "w", encoding="utf8", newline="\n").write(open(os.path.join(D, "..", "game", "sw.js"), encoding="utf8").read())
s = open(f, encoding="utf8").read(); assert "{/*PRINTS*/}" in s and "[/*STUKS*/]" in s and "/*JS*/" in s
s = s.replace("{/*PRINTS*/}", json.dumps({n: p(n) for n in files})).replace("[/*STUKS*/]", json.dumps(names)).replace("/*JS*/", p("index.js")); open(f, "w", encoding="utf8", newline="\n").write(s); print("gestempeld", len(files), "in", len(names), "stukken")
