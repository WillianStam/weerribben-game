"""Cuts the game package into pieces along the borders of its files, so that a phone only fetches what has changed.
The cuts depend on the names of the files, not on their place: something new in the middle leaves the other pieces alone."""
import hashlib, struct, sys

def files(d):
    assert d[:4] == b"GDPC"
    ver = struct.unpack("<I", d[4:8])[0]; base = struct.unpack("<Q", d[24:32])[0]; at = struct.unpack("<Q", d[32:40])[0] if ver >= 3 else 96
    many = struct.unpack("<I", d[at:at + 4])[0]; p = at + 4; out = []
    for _ in range(many):
        n = struct.unpack("<I", d[p:p + 4])[0]; name = d[p + 4:p + 4 + n].rstrip(b"\0").decode(); p += 4 + n
        o, s = struct.unpack("<QQ", d[p:p + 16]); p += 36; out.append((base + o, s, name))
    return at, sorted(out)

def cut(d, least=150_000, most=1_600_000):
    at, all_ = files(d); marks = [0, all_[0][0]]; last = marks[-1]
    for (o, s, name), nxt in zip(all_, all_[1:]):
        size = nxt[0] - last
        # A place to cut is any file with the right sort of name.
        if size >= most or size >= least and int(hashlib.md5(name.encode()).hexdigest(), 16) % 4 == 0: last = nxt[0]; marks.append(last)
    if at > last: marks.append(at)
    marks.append(len(d)); marks = sorted(set(marks))
    return [d[a:b] for a, b in zip(marks, marks[1:])]

if __name__ == "__main__":
    had = set()
    for f in sys.argv[1:]:
        d = open(f, "rb").read(); parts = cut(d); assert b"".join(parts) == d
        names = [hashlib.sha1(q).hexdigest()[:12] for q in parts]; new = sum(len(q) for q, n in zip(parts, names) if n not in had)
        print(f"{f}: {len(d)/1e6:.1f} MB in {len(parts)} stukken, nieuw {new/1e6:.2f} MB"); had |= set(names)
