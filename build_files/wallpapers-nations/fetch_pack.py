#!/usr/bin/env python3
"""Fetch one Commons photograph per (country, region) into wallpapers-nations/.

Picks only real photographs from Wikimedia Commons shot between 2005 and 2014
under a free licence, crops them to 16:10 at 1920x1200 and records the full
attribution used by CREDITS.md.
"""

import json, os, re, sys, urllib.parse, urllib.request

UA = {"User-Agent": "Aeropulse7-wallpaper-picker/1.0 (https://github.com/arikcnovais/aeroium)"}
OUT = os.path.dirname(os.path.abspath(__file__))
CACHE = "/tmp/wp-cache.json"

# country dir, region slug, display label, commons search
PICKS = [
    # already have a hero shot per country; these add the rest of the pack
    ("usa", "yosemite", "United States - Yosemite", "Yosemite Valley"),
    ("usa", "grand-canyon", "United States - Grand Canyon", "Grand Canyon South Rim"),
    ("usa", "pacific-coast", "United States - Pacific Coast", "Bixby Creek Bridge Big Sur"),
    ("usa", "new-england", "United States - New England", "Vermont autumn foliage"),
    ("usa", "hawaii", "United States - Hawaii", "Na Pali Coast Kauai"),
    ("brazil", "amazonia", "Brazil - Amazônia", "Amazon rainforest Manaus"),
    ("brazil", "lencois-maranhenses", "Brazil - Lençóis Maranhenses", "Lençóis Maranhenses"),
    ("brazil", "pantanal", "Brazil - Pantanal", "Transpantaneira"),
    ("brazil", "iguacu", "Brazil - Iguaçu Falls", "Iguazu Falls"),
    ("brazil", "chapada-diamantina", "Brazil - Chapada Diamantina", "Chapada Diamantina"),
    ("australia", "great-barrier-reef", "Australia - Great Barrier Reef", "Great Barrier Reef aerial"),
    ("australia", "blue-mountains", "Australia - Blue Mountains", "Blue Mountains Three Sisters"),
    ("australia", "great-ocean-road", "Australia - Great Ocean Road", "Twelve Apostles Victoria"),
    ("australia", "kakadu", "Australia - Kakadu", "Kakadu wetland"),
    ("australia", "sydney", "Australia - Sydney Harbour", "Sydney Opera House harbour"),
    ("canada", "niagara", "Canada - Niagara Falls", "Niagara Falls"),
    ("canada", "peggys-cove", "Canada - Peggy's Cove", "Peggy's Cove lighthouse"),
    ("canada", "bc-coast", "Canada - Pacific Northwest", "Pacific Rim National Park Vancouver Island"),
    ("canada", "yukon", "Canada - Yukon", "Aurora Yukon night"),
    ("canada", "banff", "Canada - Banff", "Lake Louise Banff"),
    ("japan", "kyoto", "Japan - Kyoto", "Kinkaku-ji golden pavilion"),
    ("japan", "tokyo", "Japan - Tokyo", "Tokyo skyline Shinjuku"),
    ("japan", "hokkaido", "Japan - Hokkaido", "Hokkaido landscape mountains"),
    ("japan", "okinawa", "Japan - Okinawa", "Okinawa beach"),
    ("japan", "miyajima", "Japan - Miyajima", "Itsukushima Shrine torii"),
    ("germany", "black-forest", "Germany - Black Forest", "Black Forest Titisee"),
    ("germany", "rhine", "Germany - Rhine Valley", "Rhine valley vineyard"),
    ("germany", "berlin", "Germany - Berlin", "Brandenburg Gate Berlin"),
    ("germany", "bavarian-alps", "Germany - Bavarian Alps", "Zugspitze Bavaria Alps"),
    ("germany", "saxon-switzerland", "Germany - Saxon Switzerland", "Bastei rocks Elbe"),
    ("uk", "highlands", "United Kingdom - Highlands", "Glencoe Scottish Highlands"),
    ("uk", "lake-district", "United Kingdom - Lake District", "Ullswater Lake District"),
    ("uk", "dover", "United Kingdom - White Cliffs", "White Cliffs of Dover"),
    ("uk", "cotswolds", "United Kingdom - Cotswolds", "Bibury Cotswolds"),
    ("uk", "snowdonia", "United Kingdom - Snowdonia", "Snowdonia mountains Wales"),
    ("france", "provence", "France - Provence", "Valensole lavender field"),
    ("france", "mont-saint-michel", "France - Mont Saint-Michel", "Mont Saint-Michel"),
    ("france", "alps", "France - French Alps", "Chamonix Mont Blanc"),
    ("france", "loire", "France - Loire Valley", "Chambord castle aerial"),
    ("france", "brittany", "France - Brittany", "Pointe du Raz Brittany"),
    ("india", "kerala", "India - Kerala", "Kerala backwaters"),
    ("india", "jaipur", "India - Rajasthan", "Amber Fort Jaipur"),
    ("india", "ladakh", "India - Ladakh", "Pangong Lake Ladakh"),
    ("india", "goa", "India - Goa", "Goa beach palms"),
    ("india", "western-ghats", "India - Western Ghats", "Western Ghats hills"),
    ("china", "zhangjiajie", "China - Zhangjiajie", "Zhangjiajie Wulingyuan"),
    ("china", "guilin", "China - Guilin", "Li River Guilin karst"),
    ("china", "shanghai", "China - Shanghai", "Shanghai skyline Bund"),
    ("china", "huangshan", "China - Huangshan", "Huangshan Yellow Mountain"),
    ("china", "potala", "China - Lhasa", "Potala Palace Lhasa"),
]

BAD = re.compile(r"map|diagram|chart|plan\b|logo|flag|coat.of.arms|portrait|crowd|"
                 r"statue|plaque|sign\b|poster|stamp|banknote|cover|screenshot|"
                 r"panorama.of|drawing|painting|sketch|model\b|museum|interior|"
                 r"1[0-9]{3}|18[0-9]{2}|19[0-9]{2}", re.I)
LICENSE_RANK = [("CC0", 0), ("Public domain", 0), ("CC BY 4.0", 1), ("CC BY 3.0", 1),
                ("CC BY 2.5", 1), ("CC BY 2.0", 1), ("CC BY-SA", 2)]


def strip(v):
    return re.sub(r"<[^>]+>", "", v or "").replace("&amp;", "&").strip()


def api(params):
    req = urllib.request.Request(
        "https://commons.wikimedia.org/w/api.php?" + urllib.parse.urlencode(params), headers=UA)
    with urllib.request.urlopen(req, timeout=45) as r:
        return json.load(r)


def candidates(term):
    data = api({"action": "query", "format": "json", "generator": "search",
                "gsrsearch": f"filetype:bitmap {term}", "gsrnamespace": "6",
                "gsrlimit": "40", "prop": "imageinfo",
                "iiprop": "url|extmetadata|size"})
    rows = []
    for p in data.get("query", {}).get("pages", {}).values():
        ii = (p.get("imageinfo") or [{}])[0]
        em = ii.get("extmetadata", {})
        g = lambda k: strip(em.get(k, {}).get("value", ""))
        title = p["title"][5:]
        rows.append({"title": title, "page": ii.get("descriptionurl", ""),
                     "artist": g("Artist"), "license": g("LicenseShortName"),
                     "license_url": g("LicenseUrl"), "date": g("DateTimeOriginal"),
                     "w": ii.get("width", 0), "h": ii.get("height", 0)})
    return rows


def score(c):
    m = re.search(r"(20\d{2})", c["date"])
    year = int(m.group(1)) if m else 0
    if not (2005 <= year <= 2014):
        return None
    lic = c["license"]
    rank = next((r for key, r in LICENSE_RANK if lic.startswith(key)), None)
    if rank is None:
        return None
    if c["w"] < 1800 or c["h"] >= c["w"]:
        return None
    aspect = c["w"] / c["h"]
    if not (1.25 <= aspect <= 2.1):
        return None
    if BAD.search(c["title"]):
        return None
    return (rank, -c["w"], year)


def download(slug, country, title):
    url = ("https://commons.wikimedia.org/wiki/Special:FilePath/"
           + urllib.parse.quote(title.replace(" ", "_")) + "?width=3000")
    req = urllib.request.Request(url, headers=UA)
    raw = f"/tmp/raw-{country}-{slug}.jpg"
    with urllib.request.urlopen(req, timeout=120) as r, open(raw, "wb") as f:
        f.write(r.read())
    if os.path.getsize(raw) < 60000:
        raise RuntimeError("download too small")
    os.makedirs(f"{OUT}/{country}", exist_ok=True)
    import subprocess
    subprocess.run(["magick", raw, "-auto-orient", "-resize", "1920x1200^",
                    "-gravity", "center", "-extent", "1920x1200", "-strip",
                    "-quality", "86", f"{OUT}/{country}/{slug}.jpg"], check=True)


def main():
    cache = json.load(open(CACHE)) if os.path.exists(CACHE) else {}
    used = {c["title"] for c in cache.values()}
    for country, slug, label, term in PICKS:
        key = f"{country}/{slug}"
        if key in cache:
            print(f"== {key} cached")
            continue
        try:
            rows = candidates(term)
        except Exception as e:
            print(f"!! {key} search failed: {e}")
            continue
        ranked = sorted(((score(c), c) for c in rows if score(c)), key=lambda x: x[0])
        pick = next((c for s, c in ranked if c["title"] not in used), None)
        if not pick:
            print(f"!! {key} no acceptable candidate for '{term}' ({len(rows)} results)")
            continue
        try:
            download(slug, country, pick["title"])
        except Exception as e:
            print(f"!! {key} download failed: {e}")
            continue
        pick.update({"key": key, "label": label, "country": country})
        cache[key] = pick
        used.add(pick["title"])
        json.dump(cache, open(CACHE, "w"), indent=1)
        print(f"ok {key:26} {pick['license']:14} {pick['date'][:10]:10} "
              f"{pick['w']}x{pick['h']} | {pick['title'][:60]}")


if __name__ == "__main__":
    main()
