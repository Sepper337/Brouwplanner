#!/usr/bin/env python3
import struct
import zlib
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
OUT = ROOT / "Design"
W, H = 780, 1688
S = 2
BG = "F4F1EA"
WHITE = "FFFFFF"
TEXT = "17232D"
MUTED = "5B6670"
ACCENT = "A94F1D"
ACCENT_LIGHT = "F7E4D2"
BORDER = "DDE2E5"
GREEN = "2E7D5B"
GREEN_LIGHT = "E3F0E8"
DARK = "101820"
NAVY = "17324D"
NAVY_LIGHT = "244A64"
GOLD = "D9A83E"
BLUE = "3E6B89"
RED = "B84A4A"
PURPLE = "75558C"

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
    canvas.rect((10, 88, W - 10, 190), NAVY, 28)
    canvas.rect((10, 88, 22, 190), ACCENT, 8)
    canvas.text(44, 108, title, 5, WHITE, max_width=650)
    canvas.text(46, 154, subtitle, 2, "D7E3EA", max_width=660)
    tab_bar(canvas, active)


def tab_bar(canvas, active):
    y = H - 112
    canvas.rect((10, y, W - 10, H - 28), WHITE, 0)
    canvas.line([(28, y), (W - 28, y)], BORDER, 1)
    labels = ["RECEPTEN", "RECEPT", "BROUWSTAAT", "CATALOGUS", "HULP"]
    for index, label in enumerate(labels):
        cx = 10 + (index + 0.5) * (W - 20) / 5
        color = ACCENT if index == active else MUTED
        if index == active:
            canvas.rect((cx - 66, y + 8, cx + 66, y + 90), ACCENT_LIGHT, 20)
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
    canvas.rect((38, y, 44, y + 28), ACCENT, 3)
    canvas.text(56, y, title, 3, ACCENT, max_width=W - 94)
    canvas.line([(38, y + 34), (W - 38, y + 34)], BORDER, 1)


def metric(canvas, box, title, value, unit="", color=ACCENT):
    canvas.card(box)
    x0, y0, x1, _ = box
    canvas.rect((x0 + 20, y0, x1 - 20, y0 + 6), color, 3)
    canvas.circle(x1 - 32, y0 + 30, 8, color)
    canvas.text(x0 + 20, y0 + 18, title, 2, MUTED, max_width=x1 - x0 - 70)
    canvas.text(x0 + 20, y0 + 58, value, 4, color, max_width=x1 - x0 - 40)
    if unit:
        canvas.text(x0 + 20, y0 + 105, unit, 2, MUTED)


def list_row(canvas, y, title, subtitle, value=None, height=112, fill=WHITE, accent=ACCENT):
    canvas.card((36, y, W - 36, y + height), fill=fill, radius=18)
    canvas.circle(76, y + height / 2, 22, ACCENT_LIGHT)
    canvas.circle(76, y + height / 2, 9, accent)
    canvas.text(112, y + 20, title, 3, TEXT, max_width=440)
    canvas.text(112, y + 62, subtitle, 2, MUTED, max_width=480)
    if value:
        canvas.text(W - 62, y + 38, value, 3, accent, max_width=180, align="right")
    else:
        canvas.text(W - 60, y + 38, ">", 4, MUTED)


def screen_recipes():
    canvas = Canvas(W, H)
    status(canvas, "BROUWPLANNER", "JOUW BROUWCOLLECTIE", 0)
    canvas.circle(700, 138, 32, ACCENT)
    canvas.text(700, 119, "+", 5, WHITE, align="center")
    canvas.card((36, 220, W - 36, 374), fill=NAVY, outline=NAVY)
    canvas.text(58, 244, "3 RECEPTEN", 5, WHITE)
    canvas.text(58, 306, "30 + 25 + 20 LITER", 3, "D7E3EA")
    canvas.rect((58, 340, 300, 360), ACCENT, 10)
    canvas.text(179, 341, "LOKAAL", 2, WHITE, align="center")
    section(canvas, 414, "RECENT BEWERKT")
    list_row(canvas, 470, "HUIS TRIPEL", "30 L • 12 MAART 2026", "18,5 °P", 126, accent=GOLD)
    list_row(canvas, 612, "WITBIER", "25 L • 8 MAART 2026", "12,0 °P", 126, accent=GREEN)
    list_row(canvas, 754, "PALE ALE", "20 L • 28 FEBRUARI 2026", "11,5 °P", 126, accent=BLUE)
    canvas.rect((36, 916, W - 36, 992), ACCENT, 20)
    canvas.text(W / 2, 938, "+  NIEUW BROUWSEL", 3, WHITE, align="center")
    section(canvas, 1032, "SNEL OVERZICHT")
    metric(canvas, (36, 1088, 380, 1244), "BROUWSELS", "3", "IN JOUW BIBLIOTHEEK", ACCENT)
    metric(canvas, (400, 1088, W - 36, 1244), "EIGEN ITEMS", "2", "INGREDIËNTEN", GREEN)
    canvas.card((36, 1280, W - 36, 1480), fill=ACCENT_LIGHT, outline=ACCENT_LIGHT)
    canvas.text(58, 1304, "VAN RECEPT NAAR BROUWDAG", 3, ACCENT, max_width=660)
    wrapped(canvas, 58, 1352, "Vier duidelijke fasen brengen je van ingrediënten naar bottelen zonder één lang formulier.", 48, 2, TEXT, 32)
    return canvas.finish()


def screen_recipe():
    canvas = Canvas(W, H)
    status(canvas, "HUIS TRIPEL", "RECEPTEDITOR • 30 LITER", 1)
    phases = [("OVERZICHT", 36, 168), ("INGREDIËNTEN", 214, 168), ("BROUWEN", 392, 168), ("AFWERKEN", 570, 174)]
    for index, (title, x, width) in enumerate(phases):
        active = index == 1
        canvas.rect((x, 216, x + width, 268), ACCENT if active else WHITE, 22, BORDER, 1)
        canvas.text(x + width / 2, 231, title, 2, WHITE if active else MUTED, max_width=width - 12, align="center")
    metric(canvas, (36, 296, 380, 452), "STAMWORT", "18,5", "°PLATO", ACCENT)
    metric(canvas, (400, 296, W - 36, 452), "BEGIN-SG", "1.075", "", BLUE)
    metric(canvas, (36, 472, 380, 628), "KOOKKLEUR", "12", "EBC", GOLD)
    metric(canvas, (400, 472, W - 36, 628), "BITTERHEID", "32", "IBU", GREEN)
    section(canvas, 668, "INGREDIËNTEN • 3 REGELS")
    list_row(canvas, 724, "PILSMOUT 3", "OPBRENGST 80% • 3 EBC", "4,50 KG", 104, accent=GOLD)
    list_row(canvas, 844, "MUNICH MOUT 15", "OPBRENGST 80% • 15 EBC", "1,00 KG", 104, accent=ACCENT)
    list_row(canvas, 964, "KANDIJSUIKER", "100% VERGISTBAAR", "0,50 KG", 104, accent=PURPLE)
    canvas.card((36, 1110, W - 36, 1276), fill=NAVY, outline=NAVY)
    canvas.text(58, 1134, "VOLGENDE FASE", 2, "D7E3EA")
    canvas.text(58, 1176, "BROUWPROCES", 4, WHITE)
    canvas.text(58, 1230, "MAISCH • HOP • WATER", 2, "D7E3EA")
    canvas.rect((36, 1310, W - 36, 1386), ACCENT, 20)
    canvas.text(W / 2, 1332, "VOLGENDE: BROUWPROCES  >", 3, WHITE, align="center")
    canvas.text(W / 2, 1430, "MINDER SCROLLEN • ALLE VELDEN BEHOUDEN", 2, MUTED, align="center")
    return canvas.finish()


def screen_brew_sheet():
    canvas = Canvas(W, H)
    status(canvas, "BROUWSTAAT", "HUIS TRIPEL • 30 LITER", 2)
    canvas.rect((36, 216, W - 36, 288), ACCENT, 18)
    canvas.text(W / 2, 238, "PRINT VIA AIRPRINT", 3, WHITE, align="center")
    canvas.rect((36, 308, W - 36, 380), WHITE, 18, ACCENT, 2)
    canvas.text(W / 2, 330, "DEEL BROUWSTAAT", 3, ACCENT, align="center")
    metric(canvas, (36, 410, 380, 566), "MAISCHWATER", "52,5", "LITER", BLUE)
    metric(canvas, (400, 410, W - 36, 566), "SPOELWATER", "18,2", "LITER", GREEN)
    metric(canvas, (36, 586, 380, 742), "BITTERHEID", "32", "IBU", ACCENT)
    metric(canvas, (400, 586, W - 36, 742), "KOOKKLEUR", "12", "EBC", GOLD)
    canvas.card((36, 778, W - 36, 942), fill=NAVY, outline=NAVY)
    canvas.circle(82, 860, 28, GREEN)
    canvas.line([(68, 860), (79, 871), (98, 848)], WHITE, 4)
    canvas.text(130, 812, "KLAAR VOOR DE BROUWDAG", 3, WHITE, max_width=560)
    canvas.text(130, 862, "70 MIN KOKEN • US-05", 2, "D7E3EA")
    section(canvas, 982, "VOLLEDIGE BROUWSTAAT")
    canvas.card((36, 1038, W - 36, 1450))
    canvas.text(58, 1062, "ALLE DETAILS", 3, ACCENT)
    canvas.text(W - 58, 1062, ">", 3, MUTED, align="right")
    canvas.line([(58, 1110), (W - 58, 1110)], BORDER, 1)
    for index, line in enumerate(["BROUWGEGEVENS", "BEGIN-SG 1.075 • 18,5 °P", "PILSMOUT 4,50 KG", "MAISCH 63 °C • 45 MIN", "HOP MAGNUM 20 G"]):
        canvas.text(58, 1150 + index * 48, line, 2, TEXT if index == 0 else MUTED, max_width=660)
    canvas.rect((58, 1390, W - 58, 1422), ACCENT_LIGHT, 12)
    canvas.text(W / 2, 1395, "TIK OM ALLES TE OPENEN", 2, ACCENT, align="center")
    return canvas.finish()


def screen_catalog():
    canvas = Canvas(W, H)
    status(canvas, "CATALOGUS", "BIEREN EN INGREDIËNTEN", 3)
    canvas.rect((36, 216, W - 36, 282), WHITE, 28, BORDER, 1)
    canvas.circle(72, 247, 14, MUTED, 10)
    canvas.line([(82, 258), (94, 270)], MUTED, 3)
    canvas.text(112, 234, "ZOEK NAAM OF EIGENSCHAP", 2, MUTED, max_width=580)
    chips = [("ALLES", 36, 190), ("MOUT", 236, 150), ("HOP", 396, 130), ("GIST", 536, 208)]
    for index, (title, x, width) in enumerate(chips):
        fill = ACCENT if index == 0 else WHITE
        color = WHITE if index == 0 else MUTED
        canvas.rect((x, 308, x + width, 360), fill, 24, BORDER, 1)
        canvas.text(x + width / 2, 324, title, 2, color, align="center")
    canvas.card((36, 392, W - 36, 520), fill=NAVY, outline=NAVY)
    canvas.text(58, 416, "305 ITEMS", 4, WHITE)
    canvas.text(58, 470, "305 STANDAARD • 2 EIGEN", 2, "D7E3EA")
    canvas.rect((500, 430, W - 58, 482), ACCENT, 16)
    canvas.text((500 + W - 58) / 2, 444, "+ EIGEN", 2, WHITE, align="center")
    section(canvas, 560, "SNEL GEVONDEN")
    list_row(canvas, 616, "CITRA", "ALFAZUUR 13% • IPA", ">", 112, accent=GREEN)
    list_row(canvas, 744, "PILSMOUT 3", "OPBRENGST 80% • 3 EBC", ">", 112, accent=GOLD)
    list_row(canvas, 872, "SAFALE US-05", "20 °C • UNIVERSEEL", ">", 112, accent=BLUE)
    list_row(canvas, 1000, "KORIANDER", "GRAM • MAX 15 G/HL", ">", 112, accent=PURPLE)
    list_row(canvas, 1128, "KANDIJSUIKER WIT", "100% VERGISTBAAR", ">", 112, accent=ACCENT)
    canvas.card((36, 1280, W - 36, 1430), fill=ACCENT_LIGHT, outline=ACCENT_LIGHT)
    canvas.text(58, 1304, "JOUW EIGEN CATALOGUS", 3, ACCENT)
    wrapped(canvas, 58, 1350, "Voeg eigenschappen toe en kies je ingrediënt direct in een receptfase.", 48, 2, TEXT, 32)
    return canvas.finish()


def screen_help():
    canvas = Canvas(W, H)
    status(canvas, "HULP", "START • TOOLS • GEGEVENS", 4)
    chips = [("START", 36, 220), ("TOOLS", 266, 220), ("GEGEVENS", 496, 248)]
    for index, (title, x, width) in enumerate(chips):
        active = index == 0
        canvas.rect((x, 216, x + width, 268), ACCENT if active else WHITE, 22, BORDER, 1)
        canvas.text(x + width / 2, 231, title, 2, WHITE if active else MUTED, align="center")
    canvas.card((36, 300, W - 36, 526), fill=NAVY, outline=NAVY)
    canvas.text(58, 324, "SNEL STARTEN", 3, WHITE)
    for index, step in enumerate(["MAAK EEN BROUWSEL", "KIES EEN RECEPTFASE", "PRINT DE BROUWSTAAT"]):
        y = 382 + index * 46
        canvas.circle(76, y, 14, ACCENT)
        canvas.text(76, y - 10, str(index + 1), 2, WHITE, align="center")
        canvas.text(108, y - 10, step, 2, "D7E3EA", max_width=580)
    canvas.card((36, 556, W - 36, 682), fill=GREEN_LIGHT, outline=GREEN_LIGHT)
    canvas.circle(78, 619, 24, GREEN)
    canvas.line([(65, 619), (75, 629), (92, 607)], WHITE, 4)
    canvas.text(120, 584, "REKENKERN ACTIEF", 3, GREEN)
    canvas.text(120, 630, "563 FORMULES • LOKAAL", 2, GREEN)
    section(canvas, 722, "VEELGEBRUIKTE TOOLS")
    list_row(canvas, 778, "TEMPERATUUR", "32 °F  =  0 °C", ">", 104, accent=BLUE)
    list_row(canvas, 898, "VOLUME", "1 GALLON  =  3,785 L", ">", 104, accent=GREEN)
    list_row(canvas, 1018, "GEWICHT", "1 LBS  =  0,454 KG", ">", 104, accent=GOLD)
    canvas.card((36, 1162, W - 36, 1450), fill=ACCENT_LIGHT, outline=ACCENT_LIGHT)
    canvas.text(58, 1186, "JOUW DATA, JOUW IPHONE", 3, ACCENT, max_width=660)
    wrapped(canvas, 58, 1234, "Recepten, metingen en eigen ingrediënten blijven lokaal. Diagnostiek en cel-toelichtingen staan onder Gegevens.", 48, 2, TEXT, 32)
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
    header = Canvas(overview_width, header_height, NAVY)
    header.text(gap, 34, "BROUWPLANNER — NIEUW DESIGN", 6, WHITE)
    header.text(gap, 100, "KOPER & MARINE • RECEPTFASEN • METRIC-KAARTEN • LICHT/DONKER", 3, "D7E3EA")
    header_pixels = header.finish()
    overview = bytearray(bytes(rgb(NAVY)) * (overview_width * overview_height))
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
