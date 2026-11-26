#!/usr/bin/env python3
"""The homebrew menu icon: the game's own icon (scripts/gen-icon.py takes it
out of default.xex into src/gen/icon.generated.ico) as the 256x256 JPEG that
elf2nro wants.

    gen-nro-icon.py <icon.generated.ico> <out.jpg>
"""
import io
import struct
import sys

from PIL import Image


def main():
    data = open(sys.argv[1], "rb").read()
    # ICONDIR, then the first ICONDIRENTRY: its size and offset at bytes 8 and 12.
    size, offset = struct.unpack_from("<II", data, 6 + 8)
    image = Image.open(io.BytesIO(data[offset:offset + size])).convert("RGBA")
    # Over black, as the menu draws it: JPEG has no alpha.
    flat = Image.new("RGB", image.size, (0, 0, 0))
    flat.paste(image, mask=image.split()[3])
    flat.resize((256, 256), Image.LANCZOS).save(sys.argv[2], "JPEG", quality=95)
    return 0


if __name__ == "__main__":
    sys.exit(main())
