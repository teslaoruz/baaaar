"""Fetches the icon font (Material Symbols Rounded, Apache-2.0, 15 MB) into windows/fonts, once."""
import hashlib
import urllib.request
from pathlib import Path

COMMIT, BLOB = "10ecc14790612ca8fd164e3f4ffe9c16fc50d5b7", "ff99804f914a1db645bcf066dafa9449d9196f8d"
URL = f"https://raw.githubusercontent.com/google/material-design-icons/{COMMIT}/variablefont/MaterialSymbolsRounded%5BFILL%2CGRAD%2Copsz%2Cwght%5D.ttf"
to = Path(__file__).resolve().parent / "fonts" / "MaterialSymbolsRounded.ttf"

if not to.exists():
    print("Fetching the icon font, 15 MB")
    with urllib.request.urlopen(URL, timeout=60) as r:
        data = r.read()
    if hashlib.sha1(b"blob %d\0" % len(data) + data).hexdigest() != BLOB:        # the name git gives to exactly this file
        raise SystemExit("The icon font is not the one that was expected, so it was not kept.")
    to.parent.mkdir(exist_ok=True)
    to.write_bytes(data)
