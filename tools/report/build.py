"""Build the SignVoice report PDF (plan 15.5).

Reads report/report.html, inserts the source code appendices generated from
the real files in signvoice/, prints the page with the installed Chrome,
reads the page numbers back with pdftotext and prints a second time with
the contents and the file index filled in.

Standard library only. Run from the project root:

    py -3 -I tools/report/build.py
"""

from __future__ import annotations

import html
import re
import shutil
import subprocess
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
REPORT = ROOT / "report"
APP = ROOT / "signvoice"
BUILD = REPORT / "build"
OUT_PDF = REPORT / "SignVoice-Report.pdf"
CHROME = Path("C:/Program Files/Google/Chrome/Application/chrome.exe")
MARKER = "<!-- SOURCE-APPENDICES -->"

# ------------------------------------------------------------------ files

# Feature folders in the order the report describes them.
FEATURE_ORDER = [
    "shell", "onboarding", "home", "recognition", "translate", "library",
    "practice", "history", "settings", "capture",
]


def _lib_files() -> list[Path]:
    lib = APP / "lib"
    first = [lib / "main.dart", lib / "app.dart"]
    core = sorted((lib / "core").rglob("*.dart"))
    features: list[Path] = []
    for name in FEATURE_ORDER:
        folder = lib / "features" / name
        layer = {"domain": 0, "data": 1, "presentation": 2}
        features += sorted(
            folder.rglob("*.dart"),
            key=lambda p: (layer.get(p.relative_to(folder).parts[0], 3), str(p)),
        )
    rest = sorted(set(lib.rglob("*.dart")) - set(first + core + features))
    return first + core + features + rest


def appendix_a() -> list[Path]:
    android = APP / "android" / "app"
    kotlin = android / "src" / "main" / "kotlin" / "com" / "signvoice" / "signvoice"
    return (
        [APP / "pubspec.yaml", APP / "analysis_options.yaml"]
        + _lib_files()
        + [
            kotlin / "MainActivity.kt",
            kotlin / "LandmarkerChannel.kt",
            kotlin / "DeviceChannel.kt",
            android / "src" / "main" / "AndroidManifest.xml",
            android / "build.gradle.kts",
            android / "proguard-rules.pro",
            APP / "assets" / "models" / "model_info.json",
        ]
    )


def appendix_b() -> list[Path]:
    return sorted((APP / "test").rglob("*.dart")) + sorted(
        (APP / "integration_test").rglob("*.dart")
    )


# ------------------------------------------------------------------ highlighting

DART_KEYWORDS = """abstract as assert async await base break case catch class const
continue default do else enum export extends extension external factory false final
finally for get hide if implements import in interface is late library mixin new null
on operator override part required rethrow return sealed set show static super switch
sync this throw true try typedef var void when while with yield""".split()

KOTLIN_KEYWORDS = """as break class companion const continue data do else false final
for fun if import in init interface internal is lateinit null object override package
private protected public return super this throw true try val var when while""".split()

GRADLE_KEYWORDS = """val var if else true false null import plugins android
dependencies""".split()


def _token_re(lang: str) -> re.Pattern[str] | None:
    if lang in ("dart", "kotlin", "gradle"):
        words = {"dart": DART_KEYWORDS, "kotlin": KOTLIN_KEYWORDS, "gradle": GRADLE_KEYWORDS}[lang]
        return re.compile(
            r"(?P<com>//[^\n]*|/\*[\s\S]*?\*/)"
            r"|(?P<str>r?'''[\s\S]*?'''|r?\"\"\"[\s\S]*?\"\"\""
            r"|r?'(?:\\.|[^'\\\n])*'|r?\"(?:\\.|[^\"\\\n])*\")"
            r"|(?P<ann>@\w+)"
            r"|(?P<kw>\b(?:" + "|".join(words) + r")\b)"
            r"|(?P<typ>\b[A-Z][A-Za-z0-9_]*\b)"
            r"|(?P<num>\b\d+(?:\.\d+)?(?:[eE][-+]?\d+)?\b)"
        )
    if lang == "yaml":
        return re.compile(r"(?P<com>#[^\n]*)|(?P<str>'[^'\n]*'|\"[^\"\n]*\")|(?P<kw>^\s*[\w-]+(?=:))", re.M)
    if lang == "pro":
        return re.compile(r"(?P<com>#[^\n]*)|(?P<kw>-\w+)")
    if lang == "xml":
        return re.compile(r"(?P<com><!--[\s\S]*?-->)|(?P<str>\"[^\"]*\")|(?P<kw></?[\w:.]+|/?>)")
    if lang == "json":
        return re.compile(r"(?P<kw>\"[^\"]*\"(?=\s*:))|(?P<str>\"[^\"]*\")|(?P<num>-?\b\d+(?:\.\d+)?(?:[eE][-+]?\d+)?\b)")
    return None


def _lang(path: Path) -> str:
    name = path.name
    if name.endswith(".dart"):
        return "dart"
    if name.endswith(".kt"):
        return "kotlin"
    if name.endswith(".kts"):
        return "gradle"
    if name.endswith((".yaml", ".yml")):
        return "yaml"
    if name.endswith(".xml"):
        return "xml"
    if name.endswith(".json"):
        return "json"
    if name.endswith(".pro"):
        return "pro"
    return "text"


# Token kinds that get a colour. Each colour change is a separate text run
# in Chrome's PDF: colouring all of them gives about 13.5 MB, comments and
# strings only about 8.6 MB. The team chose full colour (13 Dec 2026).
COLOURED = {"com", "str", "kw", "typ", "num", "ann"}


def highlight(text: str, lang: str) -> list[str]:
    """Returns one HTML string per source line, spans closed at line ends."""
    pattern = _token_re(lang)
    pieces: list[tuple[str | None, str]] = []
    pos = 0
    if pattern is not None:
        for m in pattern.finditer(text):
            if m.start() > pos:
                pieces.append((None, text[pos:m.start()]))
            pieces.append((m.lastgroup, m.group()))
            pos = m.end()
    pieces.append((None, text[pos:]))

    lines: list[str] = [""]
    for kind, chunk in pieces:
        parts = chunk.split("\n")
        for i, part in enumerate(parts):
            if i > 0:
                lines.append("")
            if part:
                esc = html.escape(part, quote=False)
                coloured = kind in COLOURED
                lines[-1] += f'<span class="{kind}">{esc}</span>' if coloured else esc
    if lines and lines[-1] == "":
        lines.pop()
    return lines


def render_file(index: str, path: Path) -> tuple[str, int]:
    text = path.read_text(encoding="utf-8").replace("\r\n", "\n").expandtabs(2)
    lines = highlight(text, _lang(path))
    rel = path.relative_to(APP).as_posix()
    body = "".join(
        f'<span class="l"><span class="n">{i}</span>{line or " "}</span>'
        for i, line in enumerate(lines, start=1)
    )
    block = (
        f'<section class="srcfile">'
        f'<div class="srchead"><span class="idx">File {index}</span>'
        f'<span class="path">{html.escape(rel)}</span>'
        f'<span class="cnt">{len(lines)} lines</span></div>'
        f'<pre class="src">{body}</pre></section>\n'
    )
    return block, len(lines)


def appendix(letter: str, title: str, intro: str, files: list[Path]) -> str:
    blocks: list[str] = []
    rows: list[str] = []
    total = 0
    for k, path in enumerate(files, start=1):
        index = f"{letter}.{k}"
        block, count = render_file(index, path)
        total += count
        blocks.append(block)
        rows.append(
            f'<tr><td class="idx">{index}</td>'
            f'<td><code>{html.escape(path.relative_to(APP).as_posix())}</code></td>'
            f'<td class="r">{count}</td>'
            f'<td class="r"><span class="pg" data-file="{index}">00</span></td></tr>'
        )
    return (
        f'<section class="chapter appendix" id="app{letter.lower()}">'
        f'<h2><span class="num">{letter}</span>{title}</h2>'
        f"<p>{intro} {len(files)} files, {total:,} lines. Paths are relative to "
        f"<code>signvoice/</code>; every file is printed in full, exactly as it is "
        f"in the repository.</p>"
        f'<table class="fileindex"><thead><tr><th>File</th><th>Path</th>'
        f'<th class="r">Lines</th><th class="r">Page</th></tr></thead>'
        f'<tbody>{"".join(rows)}</tbody></table>'
        f'<div class="srcfiles">{"".join(blocks)}</div></section>\n'
    )


# ------------------------------------------------------------------ printing


def print_pdf(page: Path, pdf: Path) -> None:
    subprocess.run(
        [
            str(CHROME), "--headless", "--disable-gpu", "--no-pdf-header-footer",
            "--run-all-compositor-stages-before-draw", "--virtual-time-budget=20000",
            f"--print-to-pdf={pdf}", page.as_uri(),
        ],
        check=True,
        capture_output=True,
    )


def page_texts(pdf: Path) -> list[str]:
    result = subprocess.run(
        ["pdftotext", "-enc", "UTF-8", "-layout", str(pdf), "-"],
        check=True, capture_output=True, text=True, encoding="utf-8",
    )
    return result.stdout.split("\f")


def find_pages(pages: list[str], doc: str) -> dict[str, int]:
    """Page of each contents entry and each appendix file."""
    found: dict[str, int] = {}
    toc_entries = re.findall(
        r'<a href="#([\w-]+)">([^<]+)</a></span><span class="p" data-for="\1"', doc
    )
    for key, title in toc_entries:
        num = re.search(
            rf'<li><span class="n">([^<]*)</span><span class="t"><a href="#{key}">', doc
        ).group(1)
        title = html.unescape(title)
        heading = re.compile(
            rf"^\s*{re.escape(num)}\s*{re.escape(title)}\s*$", re.M
        ) if num else re.compile(rf"^\s*{re.escape(title)}\s*$", re.M)
        for i, text in enumerate(pages[2:], start=3):
            if heading.search(text):
                found[key] = i
                break
    for index in re.findall(r'data-file="([A-Z]\.\d+)"', doc):
        mark = re.compile(rf"File {re.escape(index)}\s")
        for i, text in enumerate(pages, start=1):
            if mark.search(text):
                found[index] = i
                break
    return found


def fill(doc: str, found: dict[str, int]) -> str:
    doc = re.sub(
        r'(<span class="p" data-for="([\w-]+)">)[^<]*(</span>)',
        lambda m: f"{m.group(1)}{found.get(m.group(2), '')}{m.group(3)}", doc,
    )
    return re.sub(
        r'(<span class="pg" data-file="([A-Z]\.\d+)">)[^<]*(</span>)',
        lambda m: f"{m.group(1)}{found.get(m.group(2), '')}{m.group(3)}", doc,
    )


def main() -> int:
    if not CHROME.exists() or shutil.which("pdftotext") is None:
        print("Needs Chrome at the standard path and pdftotext on PATH.")
        return 1
    source = (REPORT / "report.html").read_text(encoding="utf-8")
    if MARKER not in source:
        print(f"report.html has no {MARKER} line.")
        return 1
    apps = appendix(
        "A", "Flutter source code",
        "The complete source of the app: the Flutter project files, every Dart "
        "file in <code>lib/</code>, the Kotlin platform channels, the Android "
        "manifest and Gradle build file, and the model description the app reads.",
        appendix_a(),
    ) + appendix(
        "B", "Test source code",
        "The automated tests: host tests in <code>test/</code> (run with "
        "<code>flutter test</code>) and the on-device tests in "
        "<code>integration_test/</code>.",
        appendix_b(),
    )
    doc = source.replace(MARKER, apps)
    doc = doc.replace('href="report.css"', 'href="../report.css"')
    doc = doc.replace('src="screenshots/', 'src="../screenshots/')

    BUILD.mkdir(exist_ok=True)
    page = BUILD / "report-full.html"
    first = BUILD / "pass1.pdf"
    page.write_text(doc, encoding="utf-8")
    print_pdf(page, first)
    pages = page_texts(first)
    found = find_pages(pages, doc)
    missing = [k for k in re.findall(r'data-(?:for|file)="([\w.-]+)"', doc) if k not in found]
    if missing:
        print("Page not found for:", ", ".join(missing))

    page.write_text(fill(doc, found), encoding="utf-8")
    print_pdf(page, OUT_PDF)
    final = page_texts(OUT_PDF)
    print(f"{OUT_PDF.relative_to(ROOT)}: {len(final) - 1} pages, "
          f"{OUT_PDF.stat().st_size / 1e6:.1f} MB")
    if len(final) != len(pages):
        print("Warning: page count changed between passes; run again.")
    return 0


if __name__ == "__main__":
    sys.exit(main())
