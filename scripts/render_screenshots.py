#!/usr/bin/env python3
"""Turn the captured script outputs into terminal-style screenshots (PNG).

Usage: scripts/render_screenshots.py

1. Capture the outputs (each file starts with the command line that produced it):
       scripts/capture_outputs.sh        -> report/outputs/{rebuild,test,show,queries}.txt
2. Render them:
       scripts/render_screenshots.py     -> report/latex/figures/screenshots/*.png

Long outputs are cut into pages of at most MAX_LINES lines, at section
headers where possible; a table that is longer than one page is continued
on the next one with its title and column headings repeated. The text is
not changed: every picture shows the real output lines of one run.

Needs rsvg-convert (librsvg) and the DejaVu Sans Mono font (another
monospace font works too: set FONT and CHAR_WIDTH).
"""

import html
import re
import shutil
import subprocess
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
OUT_DIR = ROOT / "report" / "outputs"
IMG_DIR = ROOT / "report" / "latex" / "figures" / "screenshots"

FONT = "DejaVu Sans Mono"
FONT_SIZE = 13          # px
LINE_HEIGHT = 17        # px
CHAR_WIDTH = 7.83       # px, advance width of FONT at FONT_SIZE (0.602 em)
PAD = 14                # px
TITLE_BAR = 30          # px
MAX_LINES = 62

BG, BAR, FG = "#1e1e2e", "#313244", "#cdd6f4"
COLORS = [                                   # first match wins
    (re.compile(r"^\$ "), "#f9e2af"),
    (re.compile(r"^PASS\b"), "#a6e3a1"),
    (re.compile(r"^FAIL\b|^ERROR at|ORA-\d{5}|^\*$"), "#f38ba8"),
    (re.compile(r"^OK$|passed, 0 failed"), "#a6e3a1"),
    (re.compile(r"^(==|####)"), "#89b4fa"),
]

# Which sections start a new block, per output file.
SECTION = {
    "rebuild": None,
    "test": re.compile(r"^(########|== )"),
    "queries": re.compile(r"^==== Q\d"),
    "show": re.compile(r"^==== [A-Z_]+$"),
}
# The second line of a long answer in db/test_triggers.sql (indented 65 columns).
WRAPPED = re.compile(r"^ {65}\S")
TITLES = {
    "rebuild": "Rebuild: drop, create, populate, triggers, row counts",
    "test": "Constraint and trigger tests",
    "queries": "Analysis queries",
    "show": "Table contents",
}


def blocks(lines, pattern):
    """Split lines into blocks that each start at a section header."""
    if pattern is None:
        return [lines]
    result, current, seen_header = [], [], False
    for line in lines:
        if pattern.match(line):
            # the lines before the first header stay with the first block
            if current and seen_header:
                result.append(current)
                current = []
            seen_header = True
        current.append(line)
    if current:
        result.append(current)
    return result


def table_header(block):
    """Title + column heading lines of a SQL*Plus table (for continuations)."""
    for i, line in enumerate(block):
        if re.match(r"^-+( -+)*\s*$", line) and i > 0:
            return [block[0] + "  (continued)", ""] + block[i - 1:i + 1]
    return [block[0] + "  (continued)"]


def page_end(lines, limit):
    """Where to cut lines so that a wrapped answer of a test stays together."""
    cut = limit
    while 1 < cut < len(lines) and WRAPPED.match(lines[cut]):
        cut -= 1
    return cut


def pages(lines, pattern, max_lines=MAX_LINES):
    """Group blocks into pages of at most max_lines lines."""
    result, page = [], []
    for block in blocks(lines, pattern):
        block = strip_blank(block) + [""]
        if len(page) + len(block) <= max_lines:
            page += block
            continue
        if page:
            result.append(page)
            page = []
        if len(block) <= max_lines:
            page = block
            continue
        head = table_header(block)
        cut = page_end(block, max_lines)
        first, rest = block[:cut], block[cut:]
        result.append(first)
        step = max_lines - len(head)
        while rest:
            cut = page_end(rest, step)
            chunk, rest = head + rest[:cut], rest[cut:]
            if rest:
                result.append(chunk)
            else:
                page = chunk
    if page:
        result.append(page)
    return [strip_blank(p) for p in result]


def strip_blank(page):
    while page and not page[0].strip():
        page = page[1:]
    while page and not page[-1].strip():
        page = page[:-1]
    return page


def color(line):
    for pattern, value in COLORS:
        if pattern.search(line):
            return value
    return FG


def svg(page, title):
    # wide enough for the longest line and for the title between the window buttons
    width = int(max(PAD * 2 + CHAR_WIDTH * max(len(l) for l in page),
                    len(title) * 7.3 + 2 * 90))
    height = TITLE_BAR + PAD * 2 + LINE_HEIGHT * len(page)
    parts = [
        f'<svg xmlns="http://www.w3.org/2000/svg" width="{width}" height="{height}">',
        f'<rect width="{width}" height="{height}" rx="8" fill="{BG}"/>',
        f'<path d="M0 8 a8 8 0 0 1 8 -8 h{width - 16} a8 8 0 0 1 8 8 v{TITLE_BAR - 8} h-{width} z" fill="{BAR}"/>',
    ]
    for i, c in enumerate(("#f38ba8", "#f9e2af", "#a6e3a1")):
        parts.append(f'<circle cx="{18 + i * 20}" cy="{TITLE_BAR / 2}" r="6" fill="{c}"/>')
    parts.append(
        f'<text x="{width / 2}" y="{TITLE_BAR / 2 + 5}" fill="#a6adc8" font-family="{FONT}" '
        f'font-size="12" text-anchor="middle">{html.escape(title)}</text>')
    for i, line in enumerate(page):
        y = TITLE_BAR + PAD + LINE_HEIGHT * (i + 1) - 4
        if not line.strip():
            continue
        # textLength pins every line to the monospace grid, so no line is cut
        # off even if the font in use is slightly wider than CHAR_WIDTH.
        parts.append(
            f'<text x="{PAD}" y="{y}" fill="{color(line)}" font-family="{FONT}" '
            f'font-size="{FONT_SIZE}" textLength="{len(line) * CHAR_WIDTH:.1f}" '
            f'lengthAdjust="spacingAndGlyphs" xml:space="preserve">{html.escape(line)}</text>')
    parts.append("</svg>")
    return "\n".join(parts)


def main():
    if not shutil.which("rsvg-convert"):
        sys.exit("rsvg-convert (librsvg) is needed")
    IMG_DIR.mkdir(parents=True, exist_ok=True)
    for old in IMG_DIR.glob("*.png"):
        old.unlink()
    for name, pattern in SECTION.items():
        src = OUT_DIR / f"{name}.txt"
        if not src.exists():
            sys.exit(f"missing {src}; run scripts/capture_outputs.sh first")
        lines = src.read_text(encoding="utf-8").expandtabs(8).splitlines()
        command, body = lines[0], lines[1:]
        all_pages = pages(body, pattern)
        for n, page in enumerate(all_pages, 1):
            page = [command, ""] + page
            title = f"G8 - {TITLES[name]}" + (f"  ({n}/{len(all_pages)})" if len(all_pages) > 1 else "")
            png = IMG_DIR / f"{name}_{n:02d}.png"
            subprocess.run(["rsvg-convert", "-z", "2", "-o", str(png)],
                           input=svg(page, title).encode(), check=True)
            print(png.relative_to(ROOT))


if __name__ == "__main__":
    main()
