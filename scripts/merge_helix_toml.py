import argparse
import re
from pathlib import Path

HEADER_RE = re.compile(r"^\s*(\[\[?[^\[\]\r\n]+\]?\]?)\s*$")
NAME_RE = re.compile(r'^\s*name\s*=\s*"([^"]+)"\s*$')


def split_sections(text: str) -> list[tuple[str, list[str]]]:
    sections: list[tuple[str, list[str]]] = []
    header = ""
    lines: list[str] = []
    for line in text.splitlines():
        match = HEADER_RE.match(line)
        if match:
            if header or lines:
                sections.append((header, lines))
            header = match.group(1).strip()
            lines = [line]
        else:
            lines.append(line)
    if header or lines:
        sections.append((header, lines))
    return sections


def section_name(lines: list[str]) -> str:
    for line in lines[1:]:
        match = NAME_RE.match(line)
        if match:
            return match.group(1)
    return ""


def is_managed(header: str, lines: list[str]) -> bool:
    if header == "[language-server.abyssls]":
        return True
    if header == "[[language]]" and section_name(lines) in {"abyss", "seal"}:
        return True
    if header == "[[grammar]]" and section_name(lines) == "abyss":
        return True
    return False


def render(sections: list[tuple[str, list[str]]]) -> str:
    blocks: list[str] = []
    for _, lines in sections:
        while lines and not lines[-1].strip():
            lines = lines[:-1]
        while lines and not lines[0].strip():
            lines = lines[1:]
        if lines:
            blocks.append("\n".join(lines))
    return ("\n\n".join(blocks) + "\n") if blocks else ""


def main() -> None:
    parser = argparse.ArgumentParser()
    parser.add_argument("target")
    parser.add_argument("--snippet", default="")
    parser.add_argument("--remove", action="store_true")
    args = parser.parse_args()

    target = Path(args.target)
    existing_text = target.read_text(encoding="utf-8") if target.is_file() else ""
    kept = [
        (header, lines)
        for header, lines in split_sections(existing_text)
        if not is_managed(header, lines)
    ]
    if not args.remove:
        snippet_text = Path(args.snippet).read_text(encoding="utf-8")
        kept.extend(split_sections(snippet_text))
    output = render(kept)
    if args.remove and not target.exists():
        return
    if args.remove and not output:
        target.unlink()
        return
    target.parent.mkdir(parents=True, exist_ok=True)
    target.write_text(output, encoding="utf-8")


if __name__ == "__main__":
    main()
