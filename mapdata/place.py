"""Which village the map tools work on. PLACE=giethoorn python build.py makes the second one; without it you get Belt-Schutsloot.
Both windows are equally large; game x = RD x - OX, game z = OY - RD y."""
import os
NAME = os.environ.get("PLACE", "belt")
HERE = os.path.dirname(os.path.abspath(__file__))
OX, OY = {"belt": (200800, 520450), "giethoorn": (202550, 529440), "beulaker": (200700, 523850), "zwartsluis": (201050, 517350), "kalenberg": (193150, 532350)}[NAME]
RAW = os.path.join(HERE, "raw") if NAME == "belt" else os.path.join(HERE, "raw", NAME)
OUT = os.path.join(HERE, "..", "game", "map" if NAME == "belt" else NAME)
BOX = (OX - 2000, OY - 1750, OX + 2000, OY + 1850)
os.makedirs(RAW, exist_ok=True); os.makedirs(OUT, exist_ok=True)
