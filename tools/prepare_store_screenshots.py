#!/usr/bin/env python3
"""Arranges the UI-test captures as fastlane `deliver` expects them: <out>/<store locale>/*.png."""
import shutil
import struct
import sys
from pathlib import Path

LOCALES = {"pt-BR": "pt", "en-US": "en", "es-ES": "es", "fr-FR": "fr"}
SCREENS = ["01-home", "02-library", "03-reader", "09-rosary", "08-prayers"]
# The Catechism text exists only in Portuguese, so it is only advertised there.
EXTRA = {"pt": ["06-catechism"]}
# Sizes accepted by the 6.9" iPhone and 13" iPad slots.
SIZES = {"iphone": (1320, 2868), "ipad": (2064, 2752)}


def size(path: Path) -> tuple[int, int]:
    return struct.unpack(">II", path.read_bytes()[16:24])


def main() -> None:
    iphone, ipad, out = map(Path, sys.argv[1:4])
    for locale, slug in LOCALES.items():
        target = out / locale
        target.mkdir(parents=True, exist_ok=True)
        for device, source in (("iphone", iphone), ("ipad", ipad)):
            for index, screen in enumerate(SCREENS + EXTRA.get(slug, []), start=1):
                image = source / f"{slug}-{screen}.png"
                if not image.is_file():
                    sys.exit(f"Missing screenshot: {image}")
                if size(image) != SIZES[device]:
                    sys.exit(f"{image} is {size(image)}, expected {SIZES[device]}")
                shutil.copy2(image, target / f"{device}-{index:02d}-{screen[3:]}.png")
    print(f"{len(list(out.glob('*/*.png')))} store screenshots in {out}")


if __name__ == "__main__":
    main()
