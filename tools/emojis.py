#!/usr/bin/env python3
"""Writes config/quickshell/data/emojis.txt from the Unicode data: emoji, English name, Spanish name, search words."""
import re, unicodedata, urllib.request
import xml.etree.ElementTree as xml
from pathlib import Path

CLDR = "https://raw.githubusercontent.com/unicode-org/cldr/release-48/common"
LIST = "https://unicode.org/Public/emoji/latest/emoji-test.txt"
OUT = Path(__file__).parent.parent / "config/quickshell/data/emojis.txt"


def get(url):
    return urllib.request.urlopen(url, timeout=30).read().decode()


def plain(text):
    return "".join(c for c in unicodedata.normalize("NFD", text) if not unicodedata.combining(c)).lower()


def annotations(language):
    names, words = {}, {}
    for folder in "annotations", "annotationsDerived":
        for a in xml.fromstring(get(f"{CLDR}/{folder}/{language}.xml")).iter("annotation"):
            (names if a.get("type") == "tts" else words)[a.get("cp")] = a.text
    return names, words


(en, en_words), (es, es_words) = annotations("en"), annotations("es")
lines = []
for line in get(LIST).splitlines():
    m = re.match(r"([0-9A-F ]+?)\s*; fully-qualified\s+# (\S+) E[\d.]+ (.+)", line)
    if not m or "skin tone" in m[3]:
        continue
    key = m[2].replace("\ufe0f", "")
    if key not in en or key not in es:
        continue  # newer than the names, and than the font
    name, nombre = en[key], es[key]
    words = " ".join(w.get(key, "") for w in (en_words, es_words)).replace(" | ", " ")
    # Every word once, without accents
    search = " ".join(dict.fromkeys(plain(f"{name} {nombre} {words}").split()))
    lines.append("\t".join((m[2], name, nombre, search)))
header = "# Made by tools/emojis.py from Unicode data. © Unicode, Inc., https://www.unicode.org/license.txt"
OUT.write_text("\n".join([header, *lines]) + "\n")
print(len(lines), "emojis")
