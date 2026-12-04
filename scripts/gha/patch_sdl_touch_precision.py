#!/usr/bin/env python3
"""Use UIKit's higher-precision touch coordinates in SDL's iOS backend."""
from pathlib import Path
import sys

source = Path("SDL/src/video/uikit/SDL_uikitview.m")
if not source.is_file():
    sys.exit(f"SDL UIKit source not found: {source}")

text = source.read_text()
old = "CGPoint point = [touch locationInView:self];"
new = "CGPoint point = [touch preciseLocationInView:self];"
count = text.count(old)
if count != 1:
    sys.exit(f"Expected exactly one UIKit touch-location helper, found {count}; refusing to patch")

source.write_text(text.replace(old, new, 1))
print("Patched SDL UIKit touch coordinates to use preciseLocationInView:")
