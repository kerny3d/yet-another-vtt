# Fetch the master window's toolbar icons from Tabler Icons (MIT licence).
#
# Tabler draws with stroke="currentColor", which Godot's SVG importer cannot
# resolve; it is rewritten to white so the theme can tint each icon through the
# Button icon_*_color constants (dim at rest, white on hover, white when active).
# Godot imports the SVGs directly - no rasterising step.
#
# Adding an icon: add its Tabler name to ICONS and run this from the project root.
import os
import urllib.request

BASE = "https://raw.githubusercontent.com/tabler/tabler-icons/main/"
OUT = "assets/ui/tabler"
ICONS = ["dice-5", "brush", "square-dashed", "target", "eye", "plus",
         "dots", "chevron-down", "grid-dots", "rotate-clockwise", "pencil", "trash", "check"]


def main() -> None:
    os.makedirs(OUT, exist_ok=True)
    for name in ICONS:
        with urllib.request.urlopen(BASE + "icons/outline/%s.svg" % name, timeout=30) as r:
            svg = r.read().decode("utf-8")
        svg = svg.replace('stroke="currentColor"', 'stroke="#ffffff"')
        with open(os.path.join(OUT, name + ".svg"), "w", encoding="utf-8") as f:
            f.write(svg)
        print("   ", name)
    with urllib.request.urlopen(BASE + "LICENSE", timeout=30) as r:
        licence = r.read().decode("utf-8")
    with open(os.path.join(OUT, "LICENSE"), "w", encoding="utf-8") as f:
        f.write(licence)
    print("%d icone + LICENSE in %s" % (len(ICONS), OUT))


if __name__ == "__main__":
    main()
