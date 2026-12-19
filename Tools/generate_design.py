#!/usr/bin/env python3
import struct
import zlib
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
OUT = ROOT / "Design"
W, H = 780, 1688
S = 2
BG = "F5F2EC"
WHITE = "FFFFFF"
TEXT = "24211D"
MUTED = "7A746C"
ACCENT = "C66A1B"
ACCENT_LIGHT = "F3E2D0"
BORDER = "E4DED4"
GREEN = "2E7D5B"
GREEN_LIGHT = "E3F0E8"
DARK = "1C1C1E"

FONT = {
    "A": ["01110", "10001", "10001", "11111", "10001", "10001", "10001"],
    "B": ["11110", "10001", "10001", "11110", "10001", "10001", "11110"],
    "C": ["01111", "10000", "10000", "10000", "10000", "10000", "01111"],
    "D": ["11110", "10001", "10001", "10001", "10001", "10001", "11110"],
    "E": ["11111", "10000", "10000", "11110", "10000", "10000", "11111"],
    "F": ["11111", "10000", "10000", "11110", "10000", "10000", "10000"],
    "G": ["01111", "10000", "10000", "10111", "10001", "10001", "01111"],
    "H": ["10001", "10001", "10001", "11111", "10001", "10001", "10001"],
    "I": ["11111", "00100", "00100", "00100", "00100", "00100", "11111"],
    "J": ["00111", "00010", "00010", "00010", "10010", "10010", "01100"],
    "K": ["10001", "10010", "10100", "11000", "10100", "10010", "10001"],
    "L": ["10000", "10000", "10000", "10000", "10000", "10000", "11111"],
    "M": ["10001", "11011", "10101", "10101", "10001", "10001", "10001"],
    "N": ["10001", "11001", "10101", "10011", "10001", "10001", "10001"],
    "O": ["01110", "10001", "10001", "10001", "10001", "10001", "01110"],
    "P": ["11110", "10001", "10001", "11110", "10000", "10000", "10000"],
    "Q": ["01110", "10001", "10001", "10001", "10101", "10010", "01101"],
    "R": ["11110", "10001", "10001", "11110", "10100", "10010", "10001"],
    "S": ["01111", "10000", "10000", "01110", "00001", "00001", "11110"],
    "T": ["11111", "00100", "00100", "00100", "00100", "00100", "00100"],
    "U": ["10001", "10001", "10001", "10001", "10001", "10001", "01110"],
    "V": ["10001", "10001", "10001", "10001", "10001", "01010", "00100"],
    "W": ["10001", "10001", "10001", "10101", "10101", "10101", "01010"],
    "X": ["10001", "10001", "01010", "00100", "01010", "10001", "10001"],
    "Y": ["10001", "10001", "01010", "00100", "00100", "00100", "00100"],
    "Z": ["11111", "00001", "00010", "00100", "01000", "10000", "11111"],
    "0": ["01110", "10001", "10011", "10101", "11001", "10001", "01110"],
    "1": ["00100", "01100", "00100", "00100", "00100", "00100", "01110"],
    "2": ["01110", "10001", "00001", "00010", "00100", "01000", "11111"],
    "3": ["11110", "00001", "00001", "01110", "00001", "00001", "11110"],
    "4": ["00010", "00110", "01010", "10010", "11111", "00010", "00010"],
    "5": ["11111", "10000", "10000", "11110", "00001", "00001", "11110"],
    "6": ["01110", "10000", "10000", "11110", "10001", "10001", "01110"],
    "7": ["11111", "00001", "00010", "00100", "01000", "01000", "01000"],
    "8": ["01110", "10001", "10001", "01110", "10001", "10001", "01110"],
    "9": ["01110", "10001", "10001", "01111", "00001", "00001", "01110"],
    " ": ["00000"] * 7,
    ".": ["00000", "00000", "00000", "00000", "00000", "00110", "00110"],
    ",": ["00000", "00000", "00000", "00000", "00110", "00110", "00100"],
    ":": ["00000", "00110", "00110", "00000", "00110", "00110", "00000"],
    ";": ["00000", "00110", "00110", "00000", "00110", "00110", "00100"],
    "-": ["00000", "00000", "00000", "11111", "00000", "00000", "00000"],
    "+": ["00000", "00100", "00100", "11111", "00100", "00100", "00000"],
    "/": ["00001", "00001", "00010", "00100", "01000", "10000", "10000"],
    "%": ["11001", "11010", "00010", "00100", "01000", "01011", "10011"],
    "(": ["00010", "00100", "01000", "01000", "01000", "00100", "00010"],
    ")": ["01000", "00100", "00010", "00010", "00010", "00100", "01000"],
    "?": ["01110", "10001", "00001", "00010", "00100", "00000", "00100"],
    "!": ["00100", "00100", "00100", "00100", "00100", "00000", "00100"],
    "=": ["00000", "00000", "11111", "00000", "11111", "00000", "00000"],
    "<": ["00010", "00100", "01000", "10000", "01000", "00100", "00010"],
    ">": ["01000", "00100", "00010", "00001", "00010", "00100", "01000"],
    "&": ["01100", "10010", "10100", "01000", "10101", "10010", "01101"],
    "'": ["00100", "00100", "00010", "00000", "00000", "00000", "00000"],
    "_": ["00000", "00000", "00000", "00000", "00000", "00000", "11111"],
    "°": ["01100", "10010", "01100", "00000", "00000", "00000", "00000"],
    "•": ["00000", "00000", "01110", "01110", "01110", "00000", "00000"],
}


def rgb(value):
    value = value.lstrip("#")
    return tuple(int(value[index:index + 2], 16) for index in (0, 2, 4))


def normalize_text(text):
    replacements = {"É": "E", "È": "E", "Ê": "E", "Ë": "E", "Ï": "I", "Ö": "O", "Ü": "U", "Ä": "A", "–": "-", "—": "-", "’": "'", "×": "X"}
    return "".join(replacements.get(character, character) for character in text.upper())


class Canvas:
    def __init__(self, width, height, background=BG, scale=S):
        self.width = width
        self.height = height
        self.scale = scale
        self.pixel_width = width * scale
        self.pixel_height = height * scale
        color = bytes(rgb(background))
        row = color * self.pixel_width
        self.pixels = bytearray(row * self.pixel_height)

    def fill_high(self, x, y, width, height, color):
        x0 = max(0, int(x))
        y0 = max(0, int(y))
        x1 = min(self.pixel_width, int(x + width))
        y1 = min(self.pixel_height, int(y + height))
        if x0 >= x1 or y0 >= y1:
            return
        row = bytes(rgb(color)) * (x1 - x0)
        for yy in range(y0, y1):
            start = (yy * self.pixel_width + x0) * 3
            self.pixels[start:start + len(row)] = row

    def rect(self, box, color, radius=0, outline=None, line_width=1):
        x0, y0, x1, y1 = [int(value * self.scale) for value in box]
        radius = int(radius * self.scale)
        if radius <= 0:
            self.fill_high(x0, y0, x1 - x0, y1 - y0, color)
        else:
            color_rgb = rgb(color)
            for yy in range(max(0, y0), min(self.pixel_height, y1)):
                for xx in range(max(0, x0), min(self.pixel_width, x1)):
                    cx = min(max(xx, x0 + radius), x1 - radius - 1)
                    cy = min(max(yy, y0 + radius), y1 - radius - 1)
                    if (xx - cx) ** 2 + (yy - cy) ** 2 <= radius ** 2:
                        index = (yy * self.pixel_width + xx) * 3
                        self.pixels[index:index + 3] = bytes(color_rgb)
        if outline:
            self.rounded_outline(box, radius / self.scale, outline, line_width)

    def rounded_outline(self, box, radius, color, line_width):
        x0, y0, x1, y1 = box
        self.rect((x0, y0, x1, y0 + line_width), color)
        self.rect((x0, y1 - line_width, x1, y1), color)
        self.rect((x0, y0, x0 + line_width, y1), color)
        self.rect((x1 - line_width, y0, x1, y1), color)

    def circle(self, cx, cy, radius, color, inner=0):
        cx *= self.scale
        cy *= self.scale
        radius *= self.scale
        inner *= self.scale
        color_rgb = bytes(rgb(color))
        for yy in range(max(0, int(cy - radius)), min(self.pixel_height, int(cy + radius + 1))):
            for xx in range(max(0, int(cx - radius)), min(self.pixel_width, int(cx + radius + 1))):
                distance = (xx - cx) ** 2 + (yy - cy) ** 2
                if inner ** 2 <= distance <= radius ** 2:
                    index = (yy * self.pixel_width + xx) * 3
                    self.pixels[index:index + 3] = color_rgb

    def line(self, points, color, width=2):
        for start, end in zip(points, points[1:]):
            x0, y0 = start[0] * self.scale, start[1] * self.scale
            x1, y1 = end[0] * self.scale, end[1] * self.scale
            steps = max(1, int(max(abs(x1 - x0), abs(y1 - y0))))
            for step in range(steps + 1):
                ratio = step / steps
                x = x0 + (x1 - x0) * ratio
                y = y0 + (y1 - y0) * ratio
                self.fill_high(x - width * self.scale / 2, y - width * self.scale / 2, width * self.scale, width * self.scale, color)

    def text(self, x, y, text, scale=3, color=TEXT, max_width=None, align="left"):
        text = normalize_text(text)
        if max_width is not None:
            while scale > 1 and self.text_width(text, scale) > max_width * self.scale:
                scale -= 1
        width = self.text_width(text, scale)
        if align == "center":
            x = x - width / (2 * self.scale)
        elif align == "right":
            x = x - width / self.scale
        cursor = int(x * self.scale)
        top = int(y * self.scale)
        pixel = max(1, int(scale * self.scale))
        for character in text:
            glyph = FONT.get(character, FONT["?"])
            for row, bits in enumerate(glyph):
                for column, bit in enumerate(bits):
                    if bit == "1":
                        self.fill_high(cursor + column * pixel, top + row * pixel, pixel, pixel, color)
            cursor += 6 * pixel

    def text_width(self, text, scale):
        return max(0, len(normalize_text(text)) * 6 * scale * self.scale - scale * self.scale)

    def card(self, box, fill=WHITE, radius=22, outline=BORDER):
        x0, y0, x1, y1 = box
        self.rect((x0, y0 + 5, x1, y1 + 5), "E9E2D8", radius)
        self.rect(box, fill, radius, outline, 1)

    def finish(self):
        output = bytearray(self.width * self.height * 3)
        for yy in range(self.height):
            for xx in range(self.width):
                totals = [0, 0, 0]
                for dy in range(self.scale):
                    for dx in range(self.scale):
                        index = ((yy * self.scale + dy) * self.pixel_width + xx * self.scale + dx) * 3
                        for channel in range(3):
                            totals[channel] += self.pixels[index + channel]
                target = (yy * self.width + xx) * 3
                count = self.scale * self.scale
                output[target:target + 3] = bytes(value // count for value in totals)
        return output


def write_png(path, width, height, pixels):
    raw = b"".join(b"\x00" + bytes(pixels[y * width * 3:(y + 1) * width * 3]) for y in range(height))

    def chunk(kind, data):
        return struct.pack(">I", len(data)) + kind + data + struct.pack(">I", zlib.crc32(kind + data) & 0xFFFFFFFF)

    header = struct.pack(">IIBBBBB", width, height, 8, 2, 0, 0, 0)
    path.write_bytes(b"\x89PNG\r\n\x1a\n" + chunk(b"IHDR", header) + chunk(b"IDAT", zlib.compress(raw, 9)) + chunk(b"IEND", b""))


def wrapped(canvas, x, y, text, max_characters, scale=2, color=MUTED, line_height=30):
    words = text.split()
    lines = []
    current = ""
    for word in words:
        candidate = (current + " " + word).strip()
        if len(candidate) > max_characters and current:
            lines.append(current)
            current = word
        else:
            current = candidate
    if current:
        lines.append(current)
    for index, line in enumerate(lines):
        canvas.text(x, y + index * line_height, line, scale, color)
    return y + len(lines) * line_height


def status(canvas, title, subtitle, active):
    canvas.rect((0, 0, W, H), DARK, 48)
    canvas.rect((10, 10, W - 10, H - 10), BG, 38)
    canvas.rect((290, 24, 490, 70), "000000", 24)
    canvas.text(42, 32, "9:41", 3, TEXT)
    canvas.rect((676, 38, 724, 54), TEXT, 4)
    canvas.rect((728, 43, 734, 49), TEXT, 2)
    canvas.rect((682, 42, 716, 50), BG, 2)
    canvas.text(36, 104, title, 5, TEXT, max_width=620)
    canvas.text(38, 154, subtitle, 2, MUTED, max_width=680)
    tab_bar(canvas, active)


def tab_bar(canvas, active):
    y = H - 112
    canvas.rect((10, y, W - 10, H - 28), WHITE, 0)
    canvas.line([(28, y), (W - 28, y)], BORDER, 1)
    labels = ["RECEPTEN", "RECEPT", "BROUWSTAAT", "CATALOGUS", "HULP"]
    for index, label in enumerate(labels):
        cx = 10 + (index + 0.5) * (W - 20) / 5
        color = ACCENT if index == active else MUTED
        icon_y = y + 28
        if index == 0:
            for offset in [-10, 0, 10]:
                canvas.rect((cx - 18 + offset / 2, icon_y - 14 + abs(offset) / 3, cx + 2 + offset / 2, icon_y + 14), color, 2)
        elif index == 1:
            for offset in [-12, 0, 12]:
                canvas.line([(cx - 20, icon_y + offset), (cx + 20, icon_y + offset)], color, 2)
                canvas.circle(cx + offset / 2, icon_y + offset, 4, color)
        elif index == 2:
            canvas.rect((cx - 18, icon_y - 4, cx + 18, icon_y + 16), color, 3)
            canvas.rect((cx - 12, icon_y - 18, cx + 12, icon_y - 2), BG, 1, color, 2)
            canvas.rect((cx - 12, icon_y + 8, cx + 12, icon_y + 22), WHITE, 1, color, 2)
        elif index == 3:
            canvas.circle(cx, icon_y, 18, color, 12)
            canvas.line([(cx - 12, icon_y + 14), (cx + 12, icon_y - 14)], color, 2)
        else:
            canvas.circle(cx, icon_y, 19, color, 16)
            canvas.text(cx, icon_y - 11, "?", 3, color, align="center")
        canvas.text(cx, y + 62, label, 2, color, max_width=140, align="center")
    canvas.rect((300, H - 20, 480, H - 14), MUTED, 3)


def section(canvas, y, title):
    canvas.text(38, y, title, 3, ACCENT)
    canvas.line([(38, y + 34), (W - 38, y + 34)], BORDER, 1)


def metric(canvas, box, title, value, unit="", color=TEXT):
    canvas.card(box)
    x0, y0, x1, _ = box
    canvas.text(x0 + 20, y0 + 18, title, 2, MUTED, max_width=x1 - x0 - 40)
    canvas.text(x0 + 20, y0 + 58, value, 4, color, max_width=x1 - x0 - 40)
    if unit:
        canvas.text(x0 + 20, y0 + 105, unit, 2, MUTED)


def list_row(canvas, y, title, subtitle, value=None, height=112, fill=WHITE):
    canvas.card((36, y, W - 36, y + height), fill=fill, radius=18)
    canvas.text(58, y + 20, title, 3, TEXT, max_width=500)
    canvas.text(58, y + 62, subtitle, 2, MUTED, max_width=540)
    if value:
        canvas.text(W - 62, y + 38, value, 3, ACCENT, max_width=180, align="right")
    else:
        canvas.text(W - 60, y + 38, ">", 4, MUTED)


def screen_recipes():
    canvas = Canvas(W, H)
    status(canvas, "BROUWPLANNER", "MIJN BROUWSELS", 0)
    canvas.circle(700, 122, 34, ACCENT)
    canvas.text(700, 103, "+", 5, WHITE, align="center")
    canvas.card((36, 210, W - 36, 296), fill=ACCENT_LIGHT, outline=ACCENT_LIGHT)
    canvas.text(58, 232, "3 RECEPTEN", 3, ACCENT)
    canvas.text(58, 266, "LOKAAL OPGESLAGEN OP DEZE IPHONE", 2, MUTED)
    section(canvas, 334, "RECENT BEWERKT")
    list_row(canvas, 390, "HUIS TRIPEL", "30 L • 12 MAART 2026", "18,5 °P", 132)
    list_row(canvas, 542, "WITBIER", "25 L • 8 MAART 2026", "12,0 °P", 132)
    list_row(canvas, 694, "PALE ALE", "20 L • 28 FEBRUARI 2026", "11,5 °P", 132)
    canvas.rect((36, 866, W - 36, 944), ACCENT, 20)
    canvas.text(W / 2, 888, "NIEUW BROUWSEL", 3, WHITE, align="center")
    section(canvas, 994, "BROUWVERWACHINGEN")
    metric(canvas, ((36, 1050, 380, 1210)), "VOLGENDE BOTTELING", "12", "DAGEN")
    metric(canvas, ((400, 1050, W - 36, 1210)), "FLESVOORRAAD", "67", "FLESSEN")
    canvas.card((36, 1240, W - 36, 1430), fill=ACCENT_LIGHT, outline=ACCENT_LIGHT)
    canvas.text(58, 1264, "TIP", 3, ACCENT)
    wrapped(canvas, 58, 1310, "Open een recept om ingrediënten, maischschema en metingen te bewerken.", 48, 2, TEXT, 32)
    return canvas.finish()


def screen_recipe():
    canvas = Canvas(W, H)
    status(canvas, "TRIPEL", "RECEPTEDITOR", 1)
    metric(canvas, (36, 210, 380, 366), "STAMWORT", "18,5", "°PLATO", ACCENT)
    metric(canvas, (400, 210, W - 36, 366), "BEGIN-SG", "1.075", "", ACCENT)
    metric(canvas, (36, 386, 380, 542), "KOOKKLEUR", "12", "EBC")
    metric(canvas, (400, 386, W - 36, 542), "BITTERHEID", "32", "IBU")
    section(canvas, 590, "GRONDSTOFFEN")
    list_row(canvas, 644, "PILSMOUT 3", "OPBRENGST 80% • 3 EBC", "4,50 KG", 100)
    list_row(canvas, 760, "MUNICH MOUT 15", "OPBRENGST 80% • 15 EBC", "1,00 KG", 100)
    list_row(canvas, 876, "KANDIJSUIKER", "100% VERGISTBAAR", "0,50 KG", 100)
    section(canvas, 1024, "MAISCHSCHEMA")
    list_row(canvas, 1078, "BÈTA-AMYLASE", "63 °C • 45 MINUTEN", ">", 100)
    list_row(canvas, 1194, "ALFA-AMYLASE", "72 °C • 20 MINUTEN", ">", 100)
    canvas.card((36, 1340, W - 36, 1480), fill=ACCENT_LIGHT, outline=ACCENT_LIGHT)
    canvas.text(58, 1364, "WATER EN VOLUMES", 3, ACCENT)
    canvas.text(58, 1410, "MAISCHWATER 52,5 L", 2, TEXT)
    canvas.text(420, 1410, "SPOELWATER 18,2 L", 2, TEXT)
    return canvas.finish()


def screen_brew_sheet():
    canvas = Canvas(W, H)
    status(canvas, "BROUWSTAAT", "TRIPEL • 30 LITER", 2)
    canvas.rect((36, 210, W - 36, 282), ACCENT, 18)
    canvas.text(W / 2, 232, "PRINT VIA AIRPRINT", 3, WHITE, align="center")
    canvas.rect((36, 302, W - 36, 374), WHITE, 18, ACCENT, 2)
    canvas.text(W / 2, 324, "DEEL BROUWSTAAT", 3, ACCENT, align="center")
    canvas.card((36, 410, W - 36, 620))
    canvas.text(58, 434, "HUIS TRIPEL", 4, TEXT)
    canvas.text(58, 486, "MAISCHWATER", 2, MUTED)
    canvas.text(58, 520, "52,5 L", 4, ACCENT)
    canvas.text(400, 486, "SPOELWATER", 2, MUTED)
    canvas.text(400, 520, "18,2 L", 4, ACCENT)
    canvas.text(58, 574, "70 MIN KOKEN  •  32 IBU  •  12 EBC", 2, MUTED)
    canvas.card((36, 656, W - 36, 1500))
    canvas.text(58, 680, "VOLLEDIGE BROUWSTAAT", 3, ACCENT)
    lines = [
        "BROUWGEGEVENS",
        "GEWENSTE LITERS: 30 L",
        "BEGIN-SG: 1.075",
        "STAMWORT: 18,5 °P",
        "GIST: SAFALE US-05",
        "",
        "MOUTEN EN GRANEN",
        "PILSMOUT: 4,50 KG",
        "MUNICH: 1,00 KG",
        "KANDIJSUIKER: 0,50 KG",
        "",
        "MAISCHSCHEMA",
        "BÈTA: 63 °C, 45 MIN",
        "ALFA: 72 °C, 20 MIN",
        "",
        "HOP",
        "MAGNUM: 20 G • 60 MIN",
        "CITRA: 30 G • 10 MIN",
        "",
        "BOTTELEN",
        "SUIKER: 8,5 G/L",
    ]
    for index, line in enumerate(lines):
        canvas.text(58, 738 + index * 36, line, 2, TEXT if line else MUTED, max_width=660)
    return canvas.finish()


def screen_catalog():
    canvas = Canvas(W, H)
    status(canvas, "CATALOGUS", "BIEREN EN INGREDIËNTEN", 3)
    canvas.rect((36, 210, W - 36, 276), WHITE, 30, BORDER, 1)
    canvas.circle(72, 241, 14, MUTED, 10)
    canvas.line([(82, 252), (94, 264)], MUTED, 3)
    canvas.text(112, 228, "ZOEK BIER OF INGREDIËNT", 2, MUTED, max_width=580)
    chips = [("ALLES", 36, 190), ("MOUT", 236, 150), ("HOP", 396, 130), ("GIST", 536, 208)]
    for index, (title, x, width) in enumerate(chips):
        fill = ACCENT if index == 0 else WHITE
        color = WHITE if index == 0 else MUTED
        canvas.rect((x, 302, x + width, 354), fill, 24, BORDER, 1)
        canvas.text(x + width / 2, 318, title, 2, color, align="center")
    section(canvas, 396, "POPULAIR IN JOUW BROUWSELS")
    list_row(canvas, 452, "CITRA", "ALFAZUUR 13% • IPA", ">", 116)
    list_row(canvas, 588, "PILSMOUT 3", "OPBRENGST 80% • 3 EBC", ">", 116)
    list_row(canvas, 724, "SAFALE US-05", "20 °C • UNIVERSEEL", ">", 116)
    list_row(canvas, 860, "KORIANDER", "GRAM • MAX 15 G/HL", ">", 116)
    list_row(canvas, 996, "KANDIJSUIKER WIT", "100% VERGISTBAAR", ">", 116)
    list_row(canvas, 1132, "WESTMALLE TRIPEL", "19,6 °P • 9,6% ALCOHOL", ">", 116)
    canvas.text(W / 2, 1310, "305 INGREDIËNTEN EN BIEREN", 2, MUTED, align="center")
    return canvas.finish()


def screen_help():
    canvas = Canvas(W, H)
    status(canvas, "HULP", "EN GEGEVENS", 4)
    canvas.card((36, 210, W - 36, 500))
    canvas.text(58, 234, "SNEL STARTEN", 3, ACCENT)
    steps = [
        "1  MAAK EEN NIEUW BROUWSEL",
        "2  VUL HET RECEPT IN",
        "3  PRINT DE BROUWSTAAT",
    ]
    for index, step in enumerate(steps):
        canvas.circle(76, 306 + index * 58, 16, ACCENT_LIGHT)
        canvas.text(76, 292 + index * 58, str(index + 1), 2, ACCENT, align="center")
        canvas.text(110, 292 + index * 58, step[2:], 2, TEXT, max_width=580)
    canvas.card((36, 530, W - 36, 646), fill=GREEN_LIGHT, outline=GREEN_LIGHT)
    canvas.circle(76, 588, 22, GREEN)
    canvas.line([(64, 588), (73, 597), (90, 576)], WHITE, 4)
    canvas.text(116, 558, "REKENKERN ACTIEF", 3, GREEN)
    canvas.text(116, 600, "563 FORMULES GELADEN", 2, GREEN)
    canvas.card((36, 678, W - 36, 1000))
    canvas.text(58, 702, "EENHEDEN OMREKENEN", 3, ACCENT)
    conversions = [("32 °F", "0 °C"), ("1 GALLON", "3,785 L"), ("1 LBS", "0,454 KG"), ("1 OZ", "28,35 G")]
    for index, (left, right) in enumerate(conversions):
        y = 762 + index * 56
        canvas.text(58, y, left, 2, TEXT)
        canvas.text(W - 58, y, right, 2, MUTED, align="right")
        if index < 3:
            canvas.line([(58, y + 36), (W - 58, y + 36)], BORDER, 1)
    canvas.card((36, 1032, W - 36, 1376))
    canvas.text(58, 1056, "OORSPRONKELIJKE TOELICHTINGEN", 3, ACCENT, max_width=660)
    for index, title in enumerate(["RENDEMENT", "MAISCHPROFIEL", "HOPGIFT", "REFRACTOMETER"]):
        y = 1120 + index * 60
        canvas.text(58, y, title, 2, TEXT)
        canvas.text(W - 58, y, ">", 3, MUTED, align="right")
    canvas.text(W / 2, 1430, "ALLE GEGEVENS BLIJVEN LOKAAL", 2, MUTED, align="center")
    return canvas.finish()


def resize_half(width, height, pixels):
    new_width, new_height = width // 2, height // 2
    output = bytearray(new_width * new_height * 3)
    for y in range(new_height):
        for x in range(new_width):
            totals = [0, 0, 0]
            for dy in range(2):
                for dx in range(2):
                    index = ((y * 2 + dy) * width + x * 2 + dx) * 3
                    for channel in range(3):
                        totals[channel] += pixels[index + channel]
            target = (y * new_width + x) * 3
            output[target:target + 3] = bytes(value // 4 for value in totals)
    return new_width, new_height, output


def main():
    OUT.mkdir(exist_ok=True)
    screens = [
        ("01-recepten.png", screen_recipes()),
        ("02-recept.png", screen_recipe()),
        ("03-brouwstaat.png", screen_brew_sheet()),
        ("04-catalogus.png", screen_catalog()),
        ("05-hulp.png", screen_help()),
    ]
    for name, pixels in screens:
        write_png(OUT / name, W, H, pixels)
        print(f"Gerenderd: {name}")
    gap = 30
    header_height = 170
    overview_width = len(screens) * W + (len(screens) + 1) * gap
    overview_height = H + header_height + gap
    header = Canvas(overview_width, header_height, "EAE3D8")
    header.text(gap, 34, "BROUWPLANNER — DESIGN OVERZICHT", 6, TEXT)
    header.text(gap, 100, "VIJF HOOFDSCHERMEN • WARM AMBER • DUIDELIJKE KAARTEN • LOKALE DATA", 3, MUTED)
    header_pixels = header.finish()
    overview = bytearray(bytes(rgb("EAE3D8")) * (overview_width * overview_height))
    for y in range(header_height):
        source_start = y * overview_width * 3
        target_start = y * overview_width * 3
        overview[target_start:target_start + overview_width * 3] = header_pixels[source_start:source_start + overview_width * 3]
    for index, (_, pixels) in enumerate(screens):
        x = gap + index * (W + gap)
        y = header_height
        for row in range(H):
            source_start = row * W * 3
            target_start = ((y + row) * overview_width + x) * 3
            overview[target_start:target_start + W * 3] = pixels[source_start:source_start + W * 3]
    write_png(OUT / "overzicht-full.png", overview_width, overview_height, overview)
    small_width, small_height, small = resize_half(overview_width, overview_height, overview)
    write_png(OUT / "overzicht.png", small_width, small_height, small)
    print(f"Gerenderd: overzicht.png ({small_width}x{small_height})")


if __name__ == "__main__":
    main()
