.pragma library

// Every icon the widget draws itself, as SVG markup ("C" stands for the color).
// They are drawn by Glyph.qml through a data: URL, never through Kirigami.Icon:
// Kirigami sends even a file path through the icon-theme loader, which probes
// thousands of theme folders before it reads the file. App icons are the exception:
// they come from the icon theme, so cards use Kirigami.Icon for those.

var icons = {
    // Panel glyphs: 24 px grid, filled, as heavy as KdeStatusBar's.
    "bell": [24, "<path fill=\"C\" d=\"M12 2.2a1.6 1.6 0 0 1 1.6 1.6v.45c3 .7 5 3.35 5 6.5v3.9l1.55 2.3c.5.75-.03 1.75-.93 1.75H4.78c-.9 0-1.43-1-.93-1.75L5.4 14.65v-3.9c0-3.15 2-5.8 5-6.5V3.8A1.6 1.6 0 0 1 12 2.2zM9.3 20.1h5.4a2.7 2.7 0 0 1-5.4 0z\"/>"],
    "moon": [24, "<path fill=\"C\" d=\"M14.6 2.6a.9.9 0 0 1 .9-.1 9.9 9.9 0 1 1-12.9 12.9.9.9 0 0 1 1.2-1.15A7.9 7.9 0 0 0 14.45 3.7a.9.9 0 0 1 .15-1.1z\"/>"],
    // UI glyphs: 16 px grid, stroked.
    "close": [16, "<path d=\"M4.5 4.5l7 7M11.5 4.5l-7 7\" fill=\"none\" stroke=\"C\" stroke-width=\"1.8\" stroke-linecap=\"round\"/>"],
    "chevron-up": [16, "<path d=\"M3.5 10L8 5.5l4.5 4.5\" fill=\"none\" stroke=\"C\" stroke-width=\"1.9\" stroke-linecap=\"round\" stroke-linejoin=\"round\"/>"],
    "chevron-down": [16, "<path d=\"M3.5 6L8 10.5L12.5 6\" fill=\"none\" stroke=\"C\" stroke-width=\"1.9\" stroke-linecap=\"round\" stroke-linejoin=\"round\"/>"],
    "pause": [16, "<g fill=\"C\"><rect x=\"4\" y=\"3\" width=\"2.8\" height=\"10\" rx=\"1\"/><rect x=\"9.2\" y=\"3\" width=\"2.8\" height=\"10\" rx=\"1\"/></g>"],
    "play": [16, "<path fill=\"C\" d=\"M5 3.2v9.6a.8.8 0 0 0 1.2.7l7.6-4.8a.8.8 0 0 0 0-1.4L6.2 2.5A.8.8 0 0 0 5 3.2z\"/>"],
    "send": [16, "<path d=\"M8 13V3.5M3.8 7.5L8 3.3l4.2 4.2\" fill=\"none\" stroke=\"C\" stroke-width=\"2\" stroke-linecap=\"round\" stroke-linejoin=\"round\"/>"],
    "moon-small": [16, "<path fill=\"C\" d=\"M9.8 1.8a.6.6 0 0 1 .6-.07 6.6 6.6 0 1 1-8.6 8.6.6.6 0 0 1 .8-.77A5.27 5.27 0 0 0 9.7 2.53a.6.6 0 0 1 .1-.73z\"/>"]
};

function hex(v) { return ("0" + Math.round(v * 255).toString(16)).slice(-2) }

// data: URL of icon `name` filled with `c` (a QML color; its alpha becomes opacity).
function url(name, c) {
    const icon = icons[name];
    if (!icon) {
        console.warn("Glyph: unknown icon", name);
        return "";
    }
    const fill = "#" + hex(c.r) + hex(c.g) + hex(c.b);
    const svg = '<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 ' + icon[0] + " " + icon[0] + '">'
        + '<g opacity="' + c.a + '">' + icon[1].replace(/"C"/g, '"' + fill + '"') + "</g></svg>";
    return "data:image/svg+xml;utf8," + encodeURIComponent(svg);
}
