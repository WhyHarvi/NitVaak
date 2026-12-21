#!/usr/bin/env python3
"""Adds a heading to each simulator capture and saves the App Store screenshots.

    python3 Release/Screenshots/build.py <folder of captures>

Captures are full-size 1320 × 2868 PNGs from the NitVaakUITests screenshot tests, used
exactly as taken. Gurbani is never retyped here: it only appears inside a capture.
"""
import html, pathlib, subprocess, sys, tempfile

CHROME = "/Applications/Google Chrome.app/Contents/MacOS/Google Chrome"
OUT = pathlib.Path(__file__).parent / "AppStore"

SAND = ("#f1ecdf", "#23251f")
MAROON = ("#4a1016", "#f6e7c8")
NIGHT = ("#0d1530", "#eef0f7")
MOSS = ("#34432a", "#f3f0e2")

# file, capture, heading, colours, width of the phone, distance of the phone from the top.
# The last two are chosen so the bottom edge falls between lines and never cuts Gurbani.
# Apple does not allow price wording such as "free" in screenshots (guideline 2.3.7).
SHOTS = [
    ("1-hukamnama", "home", "The daily Hukamnama<br>from Sri Harmandir Sahib", SAND, 1190, 709),
    ("2-home-screen-widgets", "home-widgets", "Gurbani widgets for<br>your Home Screen", MAROON, 1190, 709),
    ("3-lock-screen-widgets", "lock-screen", "The Hukamnama on<br>your Lock Screen", NIGHT, 1190, 709),
    ("4-share-picture", "share", "Share the Hukamnama<br>as a picture", SAND, 1040, 600),
    ("5-reading", "reading", "Read it in full, with<br>the Punjabi explanation", MOSS, 1190, 709),
    ("6-designs", "studio-darbar", "Choose from 11<br>widget designs", SAND, 1190, 640),
    ("7-reminder", "reminder-lock", "A daily reminder at<br>the time you choose", NIGHT, 1120, 640),
    ("8-history", "history", "Look back at past<br>Hukamnamas", MOSS, 1190, 709),
]

PAGE = """<!DOCTYPE html><meta charset="utf-8"><style>
@font-face{{font-family:NY;src:url("file:///System/Library/Fonts/NewYork.ttf");font-weight:400 1000}}
html,body{{margin:0;width:1320px;height:2868px;overflow:hidden;background:{bg}}}
h1{{position:absolute;left:0;right:0;top:0;height:{top}px;margin:0;display:flex;align-items:center;justify-content:center;
box-sizing:border-box;padding-top:36px;text-align:center;color:{ink};font:600 100px/1.18 NY,serif;letter-spacing:-.01em}}
.phone{{position:absolute;left:50%;top:{top}px;width:{width}px;transform:translateX(-50%);border-radius:{outer}px;padding:18px;
background:#0b0b0c;box-shadow:0 0 0 3px #57585a,0 40px 110px rgba(0,0,0,.34);box-sizing:content-box}}
.phone img{{display:block;width:100%;border-radius:{inner}px}}
</style><h1><span>{heading}</span></h1><div class="phone"><img src="{src}"></div>"""


def main(captures):
    OUT.mkdir(exist_ok=True)
    with tempfile.TemporaryDirectory() as tmp:
        for name, capture, heading, (bg, ink), width, top in SHOTS:
            source = (captures / f"{capture}.png").resolve()
            if not source.exists():
                sys.exit(f"Missing capture: {source}")
            inner = round(width * 0.14)
            page = pathlib.Path(tmp) / f"{name}.html"
            page.write_text(PAGE.format(bg=bg, ink=ink, top=top, width=width, inner=inner, outer=inner + 18,
                                        heading=heading, src=html.escape(source.as_uri())), encoding="utf-8")
            subprocess.run([CHROME, "--headless=new", f"--user-data-dir={tmp}/profile", "--hide-scrollbars",
                            "--allow-file-access-from-files", "--force-device-scale-factor=1",
                            "--window-size=1320,2868", "--virtual-time-budget=5000",
                            f"--screenshot={OUT / (name + '.png')}", page.as_uri()],
                           check=True, stderr=subprocess.DEVNULL, stdout=subprocess.DEVNULL)
            # The size App Store Connect's upload slot takes.
            small = OUT / "1206x2622"
            small.mkdir(exist_ok=True)
            subprocess.run(["sips", "-z", "2622", "1206", str(OUT / f"{name}.png"), "--out", str(small / f"{name}.png")],
                           check=True, stdout=subprocess.DEVNULL)
            print(name)


if __name__ == "__main__":
    main(pathlib.Path(sys.argv[1]))
