#!/usr/bin/env python3
"""Fetch one specific Commons file into the pack: fetch_title.py country/slug 'Label' 'File name.jpg'"""
import json, re, subprocess, sys, urllib.parse, urllib.request
UA = {"User-Agent": "Aeropulse7-wallpaper-picker/1.0 (https://github.com/arikcnovais/aeroium)"}
key, label, title = sys.argv[1], sys.argv[2], sys.argv[3]
p = {"action": "query", "format": "json", "titles": "File:" + title,
     "prop": "imageinfo", "iiprop": "url|extmetadata|size"}
r = urllib.request.Request("https://commons.wikimedia.org/w/api.php?" + urllib.parse.urlencode(p), headers=UA)
pg = list(json.load(urllib.request.urlopen(r, timeout=40))["query"]["pages"].values())[0]
ii = pg["imageinfo"][0]; em = ii["extmetadata"]
s = lambda k: re.sub(r"<[^>]+>", "", em.get(k, {}).get("value", "")).strip()
country, slug = key.split("/")
rec = {"title": title, "page": ii["descriptionurl"], "artist": s("Artist"),
       "license": s("LicenseShortName"), "license_url": s("LicenseUrl"),
       "date": s("DateTimeOriginal"), "w": ii["width"], "h": ii["height"],
       "key": key, "label": label, "country": country}
url = ("https://commons.wikimedia.org/wiki/Special:FilePath/"
       + urllib.parse.quote(title.replace(" ", "_")) + "?width=3000")
raw = f"/tmp/raw-{country}-{slug}.jpg"
with urllib.request.urlopen(urllib.request.Request(url, headers=UA), timeout=120) as resp, open(raw, "wb") as f:
    f.write(resp.read())
subprocess.run(["magick", raw, "-auto-orient", "-resize", "1920x1200^", "-gravity", "center",
                "-extent", "1920x1200", "-strip", "-quality", "86", f"{country}/{slug}.jpg"], check=True)
c = json.load(open("/tmp/wp-cache.json")); c[key] = rec; json.dump(c, open("/tmp/wp-cache.json", "w"), indent=1)
print("ok", key, rec["license"], rec["date"][:10], f"{rec['w']}x{rec['h']}", rec["artist"][:40])
