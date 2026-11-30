"""Fetch OSM data for the preset cities and bundle it under data/maps/.

Usage (from the repo root):  python tools/fetch_maps.py [--force]

Reads LOCATIONS from scripts/campaign_data.gd, runs the same Overpass query as
scripts/generation.gd (200 x 200 m box), keeps only the tags the game reads,
rounds coordinates to 5 decimals (~1 m; a map cell is 10 m) and writes
data/maps/<lat>_<lon>.json in the user://map_cache/ format. Cities are fetched
one at a time with a pause in between to be polite to the public servers.
"""
import json
import math
import re
import subprocess
import sys
import time
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
OUT = ROOT / "data" / "maps"
REAL_HALF = 100.0  # keep in sync with generation.gd
ENDPOINTS = [
    "https://overpass-api.de/api/interpreter",
    "https://overpass.kumi.systems/api/interpreter",
    "https://overpass.private.coffee/api/interpreter",
]
KEEP_TAGS = {"building", "building:levels", "height", "highway",
             "landuse", "natural", "leisure", "waterway"}
SKIP_HIGHWAYS = {"footway", "path", "cycleway", "steps", "track", "bridleway"}
PAUSE_S = 5.0


def locations() -> list:
    src = (ROOT / "scripts" / "campaign_data.gd").read_text(encoding="utf-8")
    pat = r'"name"\s*:\s*"([^"]+)"\s*,\s*"lat"\s*:\s*(-?[\d.]+)\s*,\s*"lon"\s*:\s*(-?[\d.]+)'
    return [(n, float(a), float(o)) for n, a, o in re.findall(pat, src)]


def query(lat: float, lon: float) -> str:
    dlat = REAL_HALF / 111000.0
    dlon = REAL_HALF / (111000.0 * max(math.cos(math.radians(lat)), 0.0001))
    bb = "%.6f,%.6f,%.6f,%.6f" % (lat - dlat, lon - dlon, lat + dlat, lon + dlon)
    parts = ["way[building]", "way[highway]", "way[natural=water]", "way[waterway]",
             "way[landuse=park]", "way[landuse=forest]", "way[natural=wood]", "way[leisure=park]"]
    return "[out:json][timeout:25];(" + "".join("%s(%s);" % (p, bb) for p in parts) + ");out geom;"


def fetch(q: str) -> dict:
    # curl uses the OS certificate store (old Python builds ship expired roots).
    last = None
    for ep in ENDPOINTS:
        r = subprocess.run(["curl", "-s", "-m", "120", "-A", "world-at-war-map-bundler/1.0",
                            "--data-urlencode", "data=" + q, ep], capture_output=True)
        try:
            data = json.loads(r.stdout.decode("utf-8"))
            if data.get("elements"):
                return data
            last = "%s: empty response %s" % (ep, data.get("remark", ""))
        except ValueError:
            last = "%s: curl exit %d, %d bytes" % (ep, r.returncode, len(r.stdout))
        print("   ", last, flush=True)
    raise RuntimeError(last)


def slim(data: dict) -> dict:
    out = []
    for el in data.get("elements", []):
        if el.get("type") != "way" or len(el.get("geometry", [])) < 2:
            continue
        tags = {k: v for k, v in el.get("tags", {}).items() if k in KEEP_TAGS}
        if tags.get("highway") in SKIP_HIGHWAYS and len(tags) == 1:
            continue
        if not tags:
            continue
        geom = [{"lat": round(p["lat"], 5), "lon": round(p["lon"], 5)} for p in el["geometry"]]
        out.append({"type": "way", "tags": tags, "geometry": geom})
    return {"elements": out}


def main() -> None:
    force = "--force" in sys.argv
    OUT.mkdir(parents=True, exist_ok=True)
    locs = locations()
    for i, (name, lat, lon) in enumerate(locs):
        path = OUT / ("%.4f_%.4f.json" % (lat, lon))
        if path.exists() and not force:
            print("skip", name)
            continue
        print("fetch", name, flush=True)
        try:
            data = slim(fetch(query(lat, lon)))
        except RuntimeError as e:
            print("   FAILED:", e, flush=True)
            continue
        path.write_text(json.dumps(data, separators=(",", ":")), encoding="utf-8")
        print("   %d ways, %d bytes" % (len(data["elements"]), path.stat().st_size), flush=True)
        if i < len(locs) - 1:
            time.sleep(PAUSE_S)


if __name__ == "__main__":
    main()
