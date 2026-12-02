#!/usr/bin/env python3
"""Regenerate PACKS.tsv and CREDITS.md from sources.json (the Commons provenance)."""
import json, re, os

ORDER = ["usa", "brazil", "australia", "canada", "japan", "germany", "uk", "france", "india", "china"]
src = json.load(open(os.path.join(os.path.dirname(os.path.abspath(__file__)), "sources.json")))

def clean(artist):
    a = re.sub(r"^This Photo (was )?taken by\s*", "", artist)
    a = re.sub(r"\s+", " ", a).strip(" ,")
    return a[:70] or "Unknown"

rows = []
for key, rec in src.items():
    if "/" not in key:
        continue
    rows.append((key, rec))
rows.sort(key=lambda r: (ORDER.index(r[0].split("/")[0]) if r[0].split("/")[0] in ORDER else 99,
                         r[1].get("label", r[0])))

with open("PACKS.tsv", "w") as f:
    f.write("# relative path\tlabel\tauthor, licence (displayed in Plasma)\n")
    for key, rec in rows:
        f.write(f"{key}\t{rec['label']}\t{clean(rec['artist'])}, {rec['license']}\n")

lines = ["# Wallpaper credits", "",
         "Every Win7 <country> - <region> wallpaper, and the Vista aurora, is a real",
         "photograph taken between 2005 and 2014, under a Creative Commons licence or",
         "in the public domain. Each was cropped to a 16:10 frame and resized to",
         "1920x1200; that resize and crop is the only change. Full licence texts are",
         "on Wikimedia Commons at the source links below.", ""]
current = None
for key, rec in rows:
    country = key.split("/")[0]
    if country != current:
        lines += [f"## {rec['label'].split(' - ')[0]}", ""]
        current = country
    lines += [f"### {rec['label']}",
              f"- Photograph: {clean(rec['artist'])}",
              f"- Date: {rec['date']}",
              f"- Licence: {rec['license']} ({rec['license_url']})",
              f"- Source: {rec['page']}", ""]
aurora = src.get("aurora")
if aurora:
    lines += ["## Vista", "", "### WinVista - Aurora",
              f"- Photograph: {clean(aurora['artist'])}", f"- Date: {aurora['date']}",
              f"- Licence: {aurora['license']} ({aurora['license_url']})",
              f"- Source: {aurora['page']}", ""]
open("CREDITS.md", "w").write("\n".join(lines))
print(f"{len(rows)} regional wallpapers, + aurora = {len(rows)+1}")
