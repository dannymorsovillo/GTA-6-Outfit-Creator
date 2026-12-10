#!/usr/bin/env python3
"""Builds the app's bundled clothing item list from the gta6-hash-database.

Source: https://github.com/NotHGM/gta6-hash-database (MIT), file data/save/items.tsv.
Only rows whose id starts with "garment_" and that have a readable game_label are kept.
Each item gets the outfit slot and character the app uses, read from its internal id:
    garment_s01_shoessneakers_mr1_004_002
                ^ type        ^ mr1 = Jason, fr1 = Lucia

Usage (from the repository root):
    python3 Scripts/build_clothing_catalog.py            # downloads the latest items.tsv
    python3 Scripts/build_clothing_catalog.py items.tsv  # or uses a local copy

Writes:
    GTA 6 Outfit Creator/Resources/ClothingItems.json
    GTA 6 Outfit Creator/Resources/ClothingItems-LICENSE.txt
"""

import csv
import io
import json
import re
import sys
import urllib.request
from pathlib import Path

REPO_RAW = "https://raw.githubusercontent.com/NotHGM/gta6-hash-database/main"
ITEMS_URL = f"{REPO_RAW}/data/save/items.tsv"
LICENSE_URL = f"{REPO_RAW}/LICENSE"

ROOT = Path(__file__).resolve().parent.parent
OUT_DIR = ROOT / "GTA 6 Outfit Creator" / "Resources"

# Type prefix -> the app's OutfitPiece.Slot raw value. Checked in order, first match wins,
# so "bracelet" must come before "bra". Types matching nothing are reported and skipped.
SLOT_RULES = [
    # Not clothing: nail polish.
    ("fingernails", None), ("toenails", None),
    ("bracelet", "accessory"),
    # Headwear
    ("hat", "headwear"), ("helmet", "headwear"), ("bandana", "headwear"),
    ("masks", "headwear"), ("wrapbalaclava", "headwear"), ("wrapbandana", "headwear"),
    # Tops (dresses, jumpsuits and swimsuits count as the outfit's top)
    ("tshirt", "top"), ("tanktop", "top"), ("shirt", "top"), ("sweatshirt", "top"),
    ("hoodie", "top"), ("jacket", "top"), ("gilet", "top"), ("bra", "top"),
    ("bodice", "top"), ("basetop", "top"), ("swimsuit", "top"), ("dress", "top"),
    ("fullbody", "top"), ("costume", "top"), ("armortorso", "top"), ("lingerie", "top"),
    # Bottoms
    ("pants", "bottom"), ("shorts", "bottom"), ("shortsports", "bottom"),
    ("skirt", "bottom"), ("undies", "bottom"), ("basebottom", "bottom"),
    # Shoes
    ("shoes", "shoes"), ("boots", "shoes"), ("socks", "shoes"),
    # Accessories
    ("necklace", "accessory"), ("piercing", "accessory"), ("rings", "accessory"),
    ("shades", "accessory"), ("specs", "accessory"), ("watch", "accessory"),
    ("gloves", "accessory"), ("goggles", "accessory"), ("headphones", "accessory"),
    ("teethaccs", "accessory"), ("towel", "accessory"), ("wrapneckgaiter", "accessory"),
]

ID_PATTERN = re.compile(r"^garment_(?:s\d+_)?([a-z]+?)_(fr1|mr1)_")
CHARACTERS = {"mr1": "jason", "fr1": "lucia"}


def slot_for(item_type):
    for prefix, slot in SLOT_RULES:
        if item_type.startswith(prefix):
            return prefix, slot
    return None, None


def read_text(source):
    if source.startswith("http"):
        with urllib.request.urlopen(source, timeout=60) as response:
            return response.read().decode("utf-8")
    return Path(source).read_text(encoding="utf-8")


def main():
    source = sys.argv[1] if len(sys.argv) > 1 else ITEMS_URL
    rows = csv.DictReader(io.StringIO(read_text(source)), delimiter="\t")

    items, seen, unmapped = [], set(), {}
    for row in rows:
        label = (row.get("game_label") or "").strip()
        match = ID_PATTERN.match(row.get("name") or "")
        if not label or not match:
            continue
        item_type, character_code = match.groups()
        prefix, slot = slot_for(item_type)
        if prefix is None:
            unmapped[item_type] = unmapped.get(item_type, 0) + 1
            continue
        if slot is None:
            continue  # deliberately skipped (not clothing)

        character = CHARACTERS[character_code]
        key = (label, character, slot)
        if key in seen:
            continue  # same name listed under several internal ids
        seen.add(key)
        items.append({
            "id": row["hash"],
            "name": label,
            "character": character,
            "slot": slot,
            # "likely" names were matched by pattern rather than read from game data.
            "unconfirmed": row.get("confidence") == "likely",
        })

    items.sort(key=lambda item: (item["slot"], item["name"].lower(), item["character"]))

    OUT_DIR.mkdir(parents=True, exist_ok=True)
    (OUT_DIR / "ClothingItems.json").write_text(
        json.dumps(items, ensure_ascii=False, separators=(",", ":")), encoding="utf-8"
    )
    # MIT asks for its notice to travel with copies of the data.
    (OUT_DIR / "ClothingItems-LICENSE.txt").write_text(
        "Clothing item names in ClothingItems.json come from gta6-hash-database\n"
        "(https://github.com/NotHGM/gta6-hash-database), community research, not official.\n\n"
        + read_text(LICENSE_URL),
        encoding="utf-8",
    )

    by_slot = {}
    for item in items:
        by_slot[item["slot"]] = by_slot.get(item["slot"], 0) + 1
    print(f"Wrote {len(items)} items: {by_slot}")
    if unmapped:
        print(f"Skipped unknown types (add them to SLOT_RULES): {unmapped}")


if __name__ == "__main__":
    main()
