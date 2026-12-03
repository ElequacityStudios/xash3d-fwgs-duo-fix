#!/usr/bin/env python3
"""Patch SDL's UIKit touch path to forward Apple's coalesced touch samples."""
from pathlib import Path

path = Path("SDL/src/video/uikit/SDL_uikitview.m")
source = path.read_text()

old = """        CGPoint locationInView = [self touchLocation:touch shouldNormalize:YES];
        SDL_SendTouchMotion(UIKit_GetEventTimestamp([event timestamp]),
                            touchId, (SDL_FingerID)(uintptr_t)touch, sdlwindow,
                            locationInView.x, locationInView.y, pressure);
"""
new = """        // UIKit may coalesce several high-frequency touch samples into one
        // touchesMoved callback. Forward every sample so fast movement does
        // not become a sequence of large, visibly stepped camera deltas.
        NSArray<UITouch *> *coalescedTouches = [event coalescedTouchesForTouch:touch];
        if (coalescedTouches.count > 0) {
            for (UITouch *sample in coalescedTouches) {
                CGPoint locationInView = [self touchLocation:sample shouldNormalize:YES];
                SDL_SendTouchMotion(UIKit_GetEventTimestamp([sample timestamp]),
                                    touchId, (SDL_FingerID)(uintptr_t)touch, sdlwindow,
                                    locationInView.x, locationInView.y,
                                    [self pressureForTouch:sample]);
            }
        } else {
            CGPoint locationInView = [self touchLocation:touch shouldNormalize:YES];
            SDL_SendTouchMotion(UIKit_GetEventTimestamp([event timestamp]),
                                touchId, (SDL_FingerID)(uintptr_t)touch, sdlwindow,
                                locationInView.x, locationInView.y, pressure);
        }
"""
if source.count(old) != 1:
    raise SystemExit(
        f"Expected exactly one SDL UIKit touch-motion block, found {source.count(old)}; "
        "refusing to patch an unknown SDL source version."
    )

path.write_text(source.replace(old, new))
print("Patched SDL UIKit touch motion to forward coalesced samples.")
