#!/usr/bin/env python3
"""Add and validate SEO and plain-text index metadata for every generated HTML page."""

from __future__ import annotations

import argparse
import html
import json
import re
from pathlib import Path
from urllib.parse import urljoin
from xml.etree import ElementTree as ET

NAME = "dseams Fortran"
DESCRIPTION = (
    "Fortran bindings, tutorials, and generated API reference for the d-SEAMS "
    "molecular simulation analysis engine"
)
URL = "https://fortran.dseams.info/"
REPOSITORY = "https://github.com/d-SEAMS/dseams-fortran"
IMAGE = "https://dseams.info/images/og-card.png"
DOI = "https://doi.org/10.1021/acs.jcim.0c00031"
REPO_ROOT = Path(__file__).resolve().parent.parent
TITLE = re.compile(r"<title\b[^>]*>(.*?)</title>", re.I | re.S)
HEAD = re.compile(r"</head\s*>", re.I)
REMOVE = (
    re.compile(r'<meta\b[^>]*(?:name|property)=["\'](?:description|og:[^"\']+|twitter:[^"\']+)["\'][^>]*>\s*', re.I),
    re.compile(r'<link\b[^>]*rel=["\']canonical["\'][^>]*>\s*', re.I),
    re.compile(r'<link\b[^>]*title=["\']LLMs Index["\'][^>]*>\s*', re.I),
    re.compile(r'<script\b[^>]*id=["\']seo-json-ld["\'][^>]*>.*?</script>\s*', re.I | re.S),
)


def package_version() -> str:
    fpm = REPO_ROOT / "fpm.toml"
    if fpm.is_file():
        match = re.search(r'^version\s*=\s*"([^"]+)"', fpm.read_text(encoding="utf-8"), re.M)
        if match:
            return match.group(1)
    return ""


def all_pages(root: Path) -> list[Path]:
    # Sphinx themes also ship Jinja macro fragments with an .html suffix.
    # Select complete HTML documents by structure, never by a path allowlist.
    return [
        page
        for page in sorted(root.rglob("*.html"))
        if HEAD.search(page.read_text(encoding="utf-8", errors="replace"))
    ]


def canonical(root: Path, page: Path) -> str:
    rel = page.relative_to(root)
    path = (
        ("" if rel.parent == Path(".") else rel.parent.as_posix() + "/")
        if rel.name == "index.html"
        else rel.as_posix()
    )
    return urljoin(URL, path)


def current_title(text: str, root: Path, page: Path) -> str:
    match = TITLE.search(text)
    value = re.sub(r"<[^>]+>", "", match.group(1)) if match else ""
    value = " ".join(html.unescape(value).split())
    return value or page.relative_to(root).with_suffix("").as_posix().replace("/", " - ")


def tags(title: str, description: str, page_url: str, version: str) -> str:
    esc = lambda value: html.escape(value, quote=True)
    app_node = {
        "@type": "SoftwareApplication",
        "name": NAME,
        "description": DESCRIPTION,
        "url": URL,
        "applicationCategory": "ScientificApplication",
        "citation": DOI,
    }
    code_node = {
        "@type": "SoftwareSourceCode",
        "name": NAME,
        "description": DESCRIPTION,
        "url": URL,
        "codeRepository": REPOSITORY,
        "programmingLanguage": "Fortran",
        "license": "https://opensource.org/license/mit",
        "citation": DOI,
    }
    if version:
        app_node["softwareVersion"] = version
        code_node["version"] = version
    data = {
        "@context": "https://schema.org",
        "@graph": [app_node, code_node],
    }
    values = [
        f'<meta name="description" content="{esc(description)}">',
        f'<link rel="canonical" href="{esc(page_url)}">',
        f'<link rel="alternate" type="text/plain" title="LLMs Index" href="{esc(urljoin(URL, "llms.txt"))}">',
        '<meta property="og:type" content="website">',
        f'<meta property="og:site_name" content="{esc(NAME)}">',
        f'<meta property="og:title" content="{esc(title)}">',
        f'<meta property="og:description" content="{esc(description)}">',
        f'<meta property="og:url" content="{esc(page_url)}">',
        f'<meta property="og:image" content="{esc(IMAGE)}">',
        '<meta name="twitter:card" content="summary_large_image">',
        f'<meta name="twitter:title" content="{esc(title)}">',
        f'<meta name="twitter:description" content="{esc(description)}">',
        f'<meta name="twitter:image" content="{esc(IMAGE)}">',
        '<script id="seo-json-ld" type="application/ld+json">'
        + json.dumps(data, separators=(",", ":"))
        + "</script>",
    ]
    return "\n".join(values)


def publish_llms(root: Path) -> None:
    llms_src = REPO_ROOT / "llms.txt"
    if not llms_src.is_file():
        raise RuntimeError(f"missing {llms_src}")
    llms_text = llms_src.read_text(encoding="utf-8")
    (root / "llms.txt").write_text(llms_text, encoding="utf-8")

    sections = [llms_text.strip()]
    readme = REPO_ROOT / "README.md"
    if readme.is_file():
        sections.append(
            "<!-- source: README.md -->\n\n" + readme.read_text(encoding="utf-8").strip()
        )
    docs_dir = REPO_ROOT / "docs"
    for page in sorted(
        p for p in docs_dir.rglob("*")
        if p.is_file()
        and p.suffix in {".rst", ".md"}
        and "_build" not in p.parts
        and "orgmode" not in p.parts
    ):
        rel = page.relative_to(REPO_ROOT).as_posix()
        sections.append(
            f"<!-- source: {rel} -->\n\n" + page.read_text(encoding="utf-8").strip()
        )
    (root / "llms-full.txt").write_text(
        "\n\n---\n\n".join(sections) + "\n", encoding="utf-8"
    )


def enhance(root: Path) -> None:
    root = root.resolve()
    pages = all_pages(root)
    if not pages:
        raise RuntimeError(f"no HTML pages found in {root}")
    version = package_version()
    used: set[str] = set()
    for page in pages:
        text = page.read_text(encoding="utf-8")
        title = current_title(text, root, page)
        if title in used:
            label = page.relative_to(root).with_suffix("").as_posix().replace("/", " - ")
            title = f"{title} ({label})"
        used.add(title)
        description = f"{title}. {DESCRIPTION}."
        text = TITLE.sub(f"<title>{html.escape(title)}</title>", text, count=1)
        for pattern in REMOVE:
            text = pattern.sub("", text)
        if not HEAD.search(text):
            raise RuntimeError(f"{page}: missing closing head element")
        text = HEAD.sub(
            tags(title, description, canonical(root, page), version) + "\n</head>",
            text,
            count=1,
        )
        page.write_text(text, encoding="utf-8")
    sitemap = ET.Element("urlset", xmlns="http://www.sitemaps.org/schemas/sitemap/0.9")
    for page in pages:
        ET.SubElement(ET.SubElement(sitemap, "url"), "loc").text = canonical(root, page)
    ET.ElementTree(sitemap).write(root / "sitemap.xml", encoding="utf-8", xml_declaration=True)
    (root / "robots.txt").write_text(
        "User-agent: *\n"
        "Allow: /\n"
        "Content-Signal: search=yes, ai-input=yes, ai-train=yes\n"
        "\n"
        f"Sitemap: {urljoin(URL, 'sitemap.xml')}\n"
        "\n"
        f"# Markdown index: {urljoin(URL, 'llms.txt')}\n"
        f"# Full documentation: {urljoin(URL, 'llms-full.txt')}\n",
        encoding="utf-8",
    )
    publish_llms(root)


def validate(root: Path) -> None:
    root = root.resolve()
    pages = all_pages(root)
    if not pages:
        raise RuntimeError(f"no HTML pages found in {root}")
    titles: set[str] = set()
    descriptions: set[str] = set()
    canonicals: set[str] = set()
    required = {
        ("name", "description"), ("property", "og:type"),
        ("property", "og:site_name"), ("property", "og:title"),
        ("property", "og:description"), ("property", "og:url"),
        ("property", "og:image"), ("name", "twitter:card"),
        ("name", "twitter:title"), ("name", "twitter:description"),
        ("name", "twitter:image"),
    }
    for page in pages:
        text = page.read_text(encoding="utf-8")
        found_titles = TITLE.findall(text)
        if len(found_titles) != 1:
            raise RuntimeError(f"{page}: expected exactly one title")
        title = " ".join(html.unescape(found_titles[0]).split())
        meta = {
            (kind.lower(), name.lower()): html.unescape(value)
            for kind, name, value in re.findall(
                r'<meta\b[^>]*(name|property)=["\']([^"\']+)["\'][^>]*content=["\']([^"\']*)["\'][^>]*>',
                text, re.I
            )
        }
        missing = required - meta.keys()
        if missing:
            raise RuntimeError(f"{page}: missing metadata {sorted(missing)}")
        og_images = re.findall(
            r'<meta\b[^>]*property=["\']og:image["\'][^>]*content=["\']([^"\']*)["\'][^>]*>',
            text,
            re.I,
        )
        if og_images != [IMAGE]:
            raise RuntimeError(f"{page}: expected exactly one non-empty og:image")
        if meta[("name", "twitter:image")] != IMAGE:
            raise RuntimeError(f"{page}: twitter:image must be {IMAGE}")
        page_url = canonical(root, page)
        links = re.findall(
            r'<link\b[^>]*rel=["\']canonical["\'][^>]*href=["\']([^"\']+)["\'][^>]*>',
            text, re.I
        )
        if links != [page_url] or meta[("property", "og:url")] != page_url:
            raise RuntimeError(f"{page}: canonical and og:url must be {page_url}")
        description = meta[("name", "description")]
        if title in titles or description in descriptions or page_url in canonicals:
            raise RuntimeError(f"{page}: title, description, and canonical must be unique")
        titles.add(title)
        descriptions.add(description)
        canonicals.add(page_url)
        scripts = re.findall(
            r'<script\b[^>]*type=["\']application/ld\+json["\'][^>]*>(.*?)</script>',
            text, re.I | re.S
        )
        if not any(
            {item.get("@type") for item in json.loads(script).get("@graph", [])}
            >= {"SoftwareApplication", "SoftwareSourceCode"}
            and DOI in script
            and '"softwareVersion"' in script
            for script in scripts
        ):
            raise RuntimeError(f"{page}: missing required software JSON-LD")
    locations = {node.text for node in ET.parse(root / "sitemap.xml").findall(".//{*}loc")}
    if locations != canonicals:
        raise RuntimeError("sitemap URLs do not match generated HTML canonicals")
    for asset in ("llms.txt", "llms-full.txt"):
        target = root / asset
        if not target.is_file() or target.stat().st_size == 0:
            raise RuntimeError(f"missing {asset}")
    robots = (root / "robots.txt").read_text(encoding="utf-8")
    if (
        "User-agent: *" not in robots
        or "Allow: /" not in robots
        or "Content-Signal:" not in robots
        or f"Sitemap: {urljoin(URL, 'sitemap.xml')}" not in robots
    ):
        raise RuntimeError("robots.txt must allow crawling, set Content-Signal, and name the custom-domain sitemap")
    print(f"SEO validated for {len(pages)} HTML pages")


def sphinx_build_finished(app, exception) -> None:
    if exception is None and app.builder.format == "html":
        enhance(Path(app.outdir))


if __name__ == "__main__":
    parser = argparse.ArgumentParser()
    parser.add_argument("site", type=Path)
    parser.add_argument("--check", action="store_true")
    arguments = parser.parse_args()
    (validate if arguments.check else enhance)(arguments.site)
