#!/usr/bin/env python3
import re
from dataclasses import dataclass, field
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
SOURCE = ROOT / "GEBRUIKERSHANDLEIDING.md"
OUTPUT = ROOT / "GEBRUIKERSHANDLEIDING.pdf"
PAGE_WIDTH = 595.28
PAGE_HEIGHT = 841.89
LEFT = 46.0
RIGHT = 46.0
CONTENT_WIDTH = PAGE_WIDTH - LEFT - RIGHT
BOTTOM = 58.0


def color(value):
    value = value.lstrip("#")
    return tuple(int(value[index:index + 2], 16) / 255 for index in (0, 2, 4))


AMBER = color("C66A1B")
AMBER_LIGHT = color("F3E2D0")
BACKGROUND = color("F5F2EC")
WHITE = color("FFFFFF")
TEXT = color("24211D")
MUTED = color("7A746C")
BORDER = color("E4DED4")
PALE = color("FAF8F4")


@dataclass
class Block:
    kind: str
    text: str = ""
    level: int = 0
    items: list = field(default_factory=list)
    rows: list = field(default_factory=list)


@dataclass
class Segment:
    text: str
    font: str


def normalized(text):
    return text.replace("→", "->").replace("–", "-").replace("—", "-")


def clean_markdown(text):
    text = re.sub(r"\[([^]]+)\]\([^)]+\)", r"\1", text)
    return text.replace("**", "").replace("`", "").strip()


def parse_inline(text, base_font="F1"):
    text = re.sub(r"\[([^]]+)\]\((#[^)]+)\)", r"\1", text)
    text = re.sub(r"\[([^]]+)\]\(([^)]+)\)", r"\1 (\2)", text)
    segments = []
    cursor = 0
    for match in re.finditer(r"(\*\*[^*]+\*\*|`[^`]+`)", text):
        if match.start() > cursor:
            segments.append(Segment(text[cursor:match.start()], base_font))
        token = match.group(0)
        if token.startswith("**"):
            segments.append(Segment(token[2:-2], "F2"))
        else:
            segments.append(Segment(token[1:-1], "F4"))
        cursor = match.end()
    if cursor < len(text):
        segments.append(Segment(text[cursor:], base_font))
    return segments


def char_factor(character, font):
    if font == "F4":
        return 0.6
    if character == " ":
        factor = 0.278
    elif character in "iljI.,;:!|'":
        factor = 0.28
    elif character in "ftr()[]-":
        factor = 0.36
    elif character in "mwMW":
        factor = 0.85
    elif character.isupper():
        factor = 0.64
    else:
        factor = 0.5
    return factor * (1.05 if font == "F2" else 1.0)


def text_width(text, font, size):
    return sum(char_factor(character, font) * size for character in normalized(text))


def split_word(word, font, size, max_width):
    parts = []
    current = ""
    for character in word:
        candidate = current + character
        if current and text_width(candidate, font, size) > max_width:
            parts.append(current)
            current = character
        else:
            current = candidate
    if current:
        parts.append(current)
    return parts or [word]


def wrap_segments(segments, max_width, size):
    words = []
    for segment in segments:
        for word in re.findall(r"\S+", normalized(segment.text)):
            words.append((word, segment.font))
    lines = []
    current = []
    current_width = 0.0
    for word, font in words:
        word_width = text_width(word, font, size)
        space_width = text_width(" ", current[-1][1], size) if current else 0.0
        if current and current_width + space_width + word_width > max_width:
            lines.append(current)
            current = []
            current_width = 0.0
            space_width = 0.0
        if word_width > max_width:
            parts = split_word(word, font, size, max_width)
            for part in parts[:-1]:
                if current:
                    lines.append(current)
                    current = []
                lines.append([(part, font)])
            current = [(parts[-1], font)]
            current_width = text_width(parts[-1], font, size)
        else:
            current.append((word, font))
            current_width += space_width + word_width
    if current:
        lines.append(current)
    return lines or [[]]


def parse_row(line):
    return [cell.strip() for cell in line.strip().strip("|").split("|")]


def is_separator(row):
    return all(re.fullmatch(r":?-{3,}:?", cell.replace(" ", "")) for cell in row)


def special_line(line):
    return not line.strip() or line.startswith(("#", "|", ">", "- ")) or re.match(r"^\d+\.\s+", line) or line.strip() == "---"


def parse_blocks(lines):
    blocks = []
    index = 0
    while index < len(lines):
        line = lines[index]
        if not line.strip():
            index += 1
            continue
        if line.strip() == "---":
            blocks.append(Block("rule"))
            index += 1
            continue
        heading = re.match(r"^(#{1,6})\s+(.+)$", line)
        if heading:
            blocks.append(Block("heading", clean_markdown(heading.group(2)), len(heading.group(1))))
            index += 1
            continue
        if line.startswith("|"):
            rows = []
            while index < len(lines) and lines[index].startswith("|"):
                rows.append(parse_row(lines[index]))
                index += 1
            if len(rows) > 1 and is_separator(rows[1]):
                rows.pop(1)
            blocks.append(Block("table", rows=rows))
            continue
        if line.startswith(">"):
            parts = []
            while index < len(lines) and lines[index].startswith(">"):
                parts.append(lines[index].lstrip(">").strip())
                index += 1
            blocks.append(Block("quote", " ".join(parts)))
            continue
        if line.startswith("- "):
            items = []
            while index < len(lines) and lines[index].startswith("- "):
                items.append(lines[index][2:].strip())
                index += 1
            blocks.append(Block("bullets", items=items))
            continue
        numbered = re.match(r"^(\d+)\.\s+(.+)$", line)
        if numbered:
            items = []
            while index < len(lines):
                match = re.match(r"^(\d+)\.\s+(.+)$", lines[index])
                if not match:
                    break
                items.append((match.group(1), match.group(2)))
                index += 1
            blocks.append(Block("numbered", items=items))
            continue
        parts = [line.strip()]
        index += 1
        while index < len(lines) and not special_line(lines[index]):
            parts.append(lines[index].strip())
            index += 1
        blocks.append(Block("paragraph", " ".join(parts)))
    return blocks


def pdf_escape(text):
    data = normalized(text).encode("cp1252", "replace")
    output = bytearray()
    for value in data:
        if value in (40, 41, 92):
            output.extend(b"\\")
            output.append(value)
        elif value < 32 or value > 126:
            output.extend(f"\\{value:03o}".encode())
        else:
            output.append(value)
    return bytes(output)


def number(value):
    return f"{value:.2f}".rstrip("0").rstrip(".")


class Page:
    def __init__(self, number_value, cover=False):
        self.number = number_value
        self.cover = cover
        self.commands = []
        self.y = 742.0
        if cover:
            self.rect(0, 0, PAGE_WIDTH, PAGE_HEIGHT, BACKGROUND)
        else:
            self.rect(LEFT, 786, 8, 8, AMBER)
            self.text(LEFT + 16, 784, "BROUWPLANNER", 8, "F2", AMBER)
            self.text_right(PAGE_WIDTH - RIGHT, 784, "GEBRUIKERSHANDLEIDING", 7, "F1", MUTED)
            self.line(LEFT, 774, PAGE_WIDTH - RIGHT, 774, BORDER, 0.7)

    def add(self, command):
        self.commands.append(command)

    def rect(self, x, y, width, height, fill=None, stroke=None, line_width=0.6):
        if fill:
            self.add(f"{number(fill[0])} {number(fill[1])} {number(fill[2])} rg")
        if stroke:
            self.add(f"{number(stroke[0])} {number(stroke[1])} {number(stroke[2])} RG {number(line_width)} w")
        self.add(f"{number(x)} {number(y)} {number(width)} {number(height)} re")
        self.add("B" if fill and stroke else "f" if fill else "S")

    def line(self, x0, y0, x1, y1, stroke=BORDER, line_width=0.6):
        self.add(f"{number(stroke[0])} {number(stroke[1])} {number(stroke[2])} RG {number(line_width)} w")
        self.add(f"{number(x0)} {number(y0)} m {number(x1)} {number(y1)} l S")

    def text(self, x, y, value, size, font="F1", fill=TEXT):
        prefix = f"BT {number(fill[0])} {number(fill[1])} {number(fill[2])} rg /{font} {number(size)} Tf 1 0 0 1 {number(x)} {number(y)} Tm (".encode("ascii")
        self.add(prefix + pdf_escape(value) + b") Tj ET")

    def text_right(self, x, y, value, size, font="F1", fill=TEXT):
        self.text(x - text_width(value, font, size), y, value, size, font, fill)

    def rich_line(self, x, y, tokens, size, fill=TEXT):
        groups = []
        for value, font in tokens:
            if groups and groups[-1][1] == font:
                groups[-1][0].append(value)
            else:
                groups.append(([value], font))
        command = bytearray(f"BT {number(fill[0])} {number(fill[1])} {number(fill[2])} rg 1 0 0 1 {number(x)} {number(y)} Tm\n".encode("ascii"))
        for index, (words, font) in enumerate(groups):
            value = " ".join(words)
            if index < len(groups) - 1:
                value += " "
            command.extend(f"/{font} {number(size)} Tf (".encode("ascii"))
            command.extend(pdf_escape(value))
            command.extend(b") Tj\n")
        command.extend(b"ET")
        self.add(bytes(command))

    def stream(self):
        output = bytearray()
        for command in self.commands:
            if isinstance(command, bytes):
                output.extend(command)
            else:
                output.extend(command.encode("ascii"))
            output.extend(b"\n")
        return bytes(output)

    def finish(self):
        if not self.cover:
            self.line(LEFT, 43, PAGE_WIDTH - RIGHT, 43, BORDER, 0.6)
            self.text(LEFT, 28, "Brouwplanner  •  iOS/iPadOS 17+", 7, "F1", MUTED)
            self.text_right(PAGE_WIDTH - RIGHT, 28, f"Pagina {self.number}", 7, "F1", MUTED)


class Renderer:
    def __init__(self, blocks, cover, toc_pages):
        self.blocks = blocks
        self.cover = cover
        self.toc_pages = toc_pages
        self.pages = []
        self.page = None
        self.heading_pages = {}
        self.in_toc = False
        self.new_page(cover=True)
        self.render_cover()
        self.new_page()

    def new_page(self, cover=False):
        if self.page:
            self.page.finish()
        self.page = Page(len(self.pages) + 1, cover)
        self.pages.append(self.page)

    def ensure(self, height):
        if self.page.y - height < BOTTOM:
            self.new_page()

    def render_cover(self):
        page = self.page
        page.rect(0, 590, PAGE_WIDTH, PAGE_HEIGHT - 590, AMBER)
        page.text(LEFT, 774, "GEBRUIKERSHANDLEIDING", 10, "F2", WHITE)
        page.text(LEFT, 706, self.cover["title"], 34, "F2", WHITE)
        tagline_lines = wrap_segments(parse_inline(self.cover["tagline"]), CONTENT_WIDTH, 14)
        y = 668
        for tokens in tagline_lines:
            page.rich_line(LEFT, y, tokens, 14, WHITE)
            y -= 20
        page.rect(LEFT, 314, CONTENT_WIDTH, 220, WHITE, BORDER)
        page.text(LEFT + 18, 504, "IN DEZE HANDLEIDING", 8, "F2", AMBER)
        y = 474
        for label, value in self.cover["metadata"]:
            page.text(LEFT + 18, y, label, 9, "F2", TEXT)
            page.text(LEFT + 150, y, value, 9, "F1", MUTED)
            page.line(LEFT + 18, y - 10, PAGE_WIDTH - RIGHT - 18, y - 10, BORDER, 0.4)
            y -= 30
        page.rect(LEFT, 196, CONTENT_WIDTH, 82, AMBER_LIGHT)
        page.rect(LEFT, 196, 4, 82, AMBER)
        quote = wrap_segments(parse_inline("De kern werkt zonder internet. Je recepten en eigen ingrediënten blijven lokaal op je iPhone of iPad."), CONTENT_WIDTH - 28, 10)
        y = 252
        for tokens in quote:
            page.rich_line(LEFT + 16, y, tokens, 10, TEXT)
            y -= 14
        version = next((value for label, value in self.cover["metadata"] if label == "Appversie"), "1.0")
        language = next((value for label, value in self.cover["metadata"] if label == "Taal"), "Nederlands")
        page.text(LEFT, 82, f"Versie {version}  •  {language}", 8, "F1", MUTED)

    def render(self):
        for block in self.blocks:
            getattr(self, f"render_{block.kind}")(block)
        self.page.finish()
        return self.pages

    def render_heading(self, block):
        if block.level == 1:
            return
        size = 17 if block.level == 2 else 12
        self.ensure(46 if block.level == 2 else 32)
        if block.level == 2:
            self.heading_pages[block.text] = self.page.number
            self.page.y -= 8
            self.page.rect(LEFT, self.page.y - 18, 4, 20, AMBER)
            self.page.text(LEFT + 12, self.page.y - 14, block.text, size, "F2", TEXT)
            self.page.line(LEFT, self.page.y - 25, PAGE_WIDTH - RIGHT, self.page.y - 25, BORDER, 0.7)
            self.page.y -= 38
            self.in_toc = block.text == "Inhoud"
        else:
            self.page.text(LEFT, self.page.y - 12, block.text, size, "F2", AMBER)
            self.page.y -= 25

    def draw_lines(self, lines, x, top, size, leading, fill=TEXT):
        y = top - size
        for tokens in lines:
            self.page.rich_line(x, y, tokens, size, fill)
            y -= leading
        return top - len(lines) * leading

    def render_paragraph(self, block):
        size = 9.4
        leading = 13.0
        lines = wrap_segments(parse_inline(block.text), CONTENT_WIDTH, size)
        self.ensure(len(lines) * leading + 7)
        self.page.y = self.draw_lines(lines, LEFT, self.page.y, size, leading)
        self.page.y -= 7

    def render_bullets(self, block):
        self.render_list(block.items, False)

    def render_numbered(self, block):
        if self.in_toc:
            self.render_toc(block.items)
            self.in_toc = False
        else:
            self.render_list([text for _, text in block.items], True, block.items)

    def render_list(self, items, numbered, numbered_items=None):
        size = 9.3
        leading = 12.8
        for index, item in enumerate(items):
            lines = wrap_segments(parse_inline(item), CONTENT_WIDTH - 22, size)
            height = len(lines) * leading + 3
            self.ensure(height)
            marker = f"{numbered_items[index][0]}." if numbered else "•"
            self.page.text(LEFT + 2, self.page.y - size, marker, size, "F2", AMBER)
            self.page.y = self.draw_lines(lines, LEFT + 22, self.page.y, size, leading)
            self.page.y -= 3
        self.page.y -= 4

    def render_toc(self, items):
        for number_value, raw in items:
            match = re.search(r"\[([^]]+)\]\(#", raw)
            label = match.group(1) if match else clean_markdown(raw)
            self.ensure(25)
            self.page.text(LEFT + 2, self.page.y - 10, f"{number_value}.", 9.2, "F2", AMBER)
            self.page.text(LEFT + 26, self.page.y - 10, label, 9.2, "F1", TEXT)
            destination = self.toc_pages.get(label)
            if destination:
                self.page.text_right(PAGE_WIDTH - RIGHT, self.page.y - 10, str(destination), 9.2, "F2", MUTED)
            self.page.line(LEFT + 26, self.page.y - 16, PAGE_WIDTH - RIGHT, self.page.y - 16, BORDER, 0.35)
            self.page.y -= 25
        self.page.y -= 5

    def render_quote(self, block):
        size = 9.2
        leading = 12.8
        lines = wrap_segments(parse_inline(block.text, "F3"), CONTENT_WIDTH - 26, size)
        height = len(lines) * leading + 14
        self.ensure(height)
        top = self.page.y
        self.page.rect(LEFT, top - height, CONTENT_WIDTH, height, AMBER_LIGHT)
        self.page.rect(LEFT, top - height, 4, height, AMBER)
        self.draw_lines(lines, LEFT + 14, top - 7, size, leading)
        self.page.y = top - height - 9

    def render_rule(self, block):
        self.ensure(20)
        self.page.line(LEFT, self.page.y - 7, PAGE_WIDTH - RIGHT, self.page.y - 7, BORDER, 0.7)
        self.page.y -= 20

    def column_widths(self, rows):
        columns = len(rows[0])
        if columns == 2:
            return [CONTENT_WIDTH * 0.32, CONTENT_WIDTH * 0.68]
        weights = []
        for column in range(columns):
            longest = max(len(clean_markdown(row[column])) for row in rows if len(row) > column)
            weights.append(max(16, min(70, longest)))
        total = sum(weights)
        minimum = CONTENT_WIDTH * 0.16
        widths = [max(minimum, CONTENT_WIDTH * weight / total) for weight in weights]
        scale = CONTENT_WIDTH / sum(widths)
        return [width * scale for width in widths]

    def table_row_height(self, row, widths, size=8.2, leading=10.4, padding=5):
        line_count = 1
        for cell, width in zip(row, widths):
            lines = wrap_segments(parse_inline(cell), width - 2 * padding, size)
            line_count = max(line_count, len(lines))
        return line_count * leading + 2 * padding

    def draw_table_row(self, row, widths, top, height, header=False, alternate=False):
        x = LEFT
        fill = AMBER if header else PALE if alternate else WHITE
        text_color = WHITE if header else TEXT
        for cell, width in zip(row, widths):
            self.page.rect(x, top - height, width, height, fill, BORDER, 0.45)
            lines = wrap_segments(parse_inline(cell, "F2" if header else "F1"), width - 10, 8.2)
            self.draw_lines(lines, x + 5, top - 5, 8.2, 10.4, text_color)
            x += width

    def render_table(self, block):
        rows = block.rows
        if not rows:
            return
        widths = self.column_widths(rows)
        header_height = self.table_row_height(rows[0], widths)
        self.ensure(header_height + 34)
        self.draw_table_row(rows[0], widths, self.page.y, header_height, header=True)
        self.page.y -= header_height
        for index, row in enumerate(rows[1:]):
            height = self.table_row_height(row, widths)
            if self.page.y - height < BOTTOM:
                self.new_page()
                self.draw_table_row(rows[0], widths, self.page.y, header_height, header=True)
                self.page.y -= header_height
            self.draw_table_row(row, widths, self.page.y, height, alternate=index % 2 == 1)
            self.page.y -= height
        self.page.y -= 10


def cover_data(lines):
    title = next(line[2:] for line in lines if line.startswith("# "))
    tagline = next(line.strip("*") for line in lines if line.startswith("**Van"))
    metadata = []
    for line in lines:
        if line.startswith("| **"):
            cells = parse_row(line)
            if len(cells) >= 2:
                metadata.append((clean_markdown(cells[0]), clean_markdown(cells[1])))
    return {"title": title, "tagline": tagline, "metadata": metadata}


def build_pdf(pages):
    objects = [None] * (7 + 2 * len(pages))
    objects[1] = b"<< /Type /Catalog /Pages 2 0 R >>"
    kids = " ".join(f"{7 + 2 * index} 0 R" for index in range(len(pages)))
    objects[2] = f"<< /Type /Pages /Kids [{kids}] /Count {len(pages)} >>".encode()
    fonts = {
        3: "Helvetica",
        4: "Helvetica-Bold",
        5: "Helvetica-Oblique",
        6: "Courier",
    }
    for identifier, name in fonts.items():
        objects[identifier] = f"<< /Type /Font /Subtype /Type1 /BaseFont /{name} /Encoding /WinAnsiEncoding >>".encode()
    for index, page in enumerate(pages):
        page_id = 7 + 2 * index
        content_id = page_id + 1
        stream = page.stream()
        objects[page_id] = (
            f"<< /Type /Page /Parent 2 0 R /MediaBox [0 0 {number(PAGE_WIDTH)} {number(PAGE_HEIGHT)}] "
            f"/Resources << /Font << /F1 3 0 R /F2 4 0 R /F3 5 0 R /F4 6 0 R >> >> "
            f"/Contents {content_id} 0 R >>"
        ).encode()
        objects[content_id] = b"<< /Length " + str(len(stream)).encode() + b" >>\nstream\n" + stream + b"endstream"
    info_id = len(objects)
    objects.append("<< /Title (Brouwplanner - Gebruikershandleiding) /Author (Brouwplanner) /Subject (Nederlandstalige gebruikershandleiding) >>".encode())
    output = bytearray(b"%PDF-1.4\n%\xe2\xe3\xcf\xd3\n")
    offsets = [0] * len(objects)
    for identifier in range(1, len(objects)):
        offsets[identifier] = len(output)
        output.extend(f"{identifier} 0 obj\n".encode())
        output.extend(objects[identifier])
        output.extend(b"\nendobj\n")
    xref = len(output)
    output.extend(f"xref\n0 {len(objects)}\n".encode())
    output.extend(b"0000000000 65535 f \n")
    for identifier in range(1, len(objects)):
        output.extend(f"{offsets[identifier]:010d} 00000 n \n".encode())
    output.extend(f"trailer\n<< /Size {len(objects)} /Root 1 0 R /Info {info_id} 0 R >>\nstartxref\n{xref}\n%%EOF\n".encode())
    return bytes(output)


def main():
    lines = SOURCE.read_text().splitlines()
    content_start = lines.index("## Inhoud")
    cover = cover_data(lines[:content_start])
    blocks = parse_blocks(lines[content_start:])
    first = Renderer(blocks, cover, {})
    first_pages = first.render()
    second = Renderer(blocks, cover, first.heading_pages)
    second_pages = second.render()
    assert len(first_pages) == len(second_pages)
    assert first.heading_pages == second.heading_pages
    data = build_pdf(second_pages)
    OUTPUT.write_bytes(data)
    print(f"Gegenereerd: {OUTPUT}")
    print(f"Paginas: {len(second_pages)}; bytes: {len(data)}; inhoudsopgave: {len(second.heading_pages)} hoofdstuken")


if __name__ == "__main__":
    main()
