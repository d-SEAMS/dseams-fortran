#!/usr/bin/env python3
"""Add and validate SEO and plain-text index metadata for every generated HTML page."""

from __future__ import annotations

import argparse
import hashlib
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
AGENT_SKILLS_SCHEMA = "https://schemas.agentskills.io/discovery/0.2.0/schema.json"
SKILL_SLUG = "dseams-fortran"
REPO_ROOT = Path(__file__).resolve().parent.parent
SECURITY_TXT_SRC = REPO_ROOT / "docs" / ".well-known" / "security.txt"
TITLE = re.compile(r"<title\b[^>]*>(.*?)</title>", re.I | re.S)
HEAD = re.compile(r"</head\s*>", re.I)
REMOVE = (
    re.compile(r'<meta\b[^>]*(?:name|property)=["\'](?:description|color-scheme|og:[^"\']+|twitter:[^"\']+)["\'][^>]*>\s*', re.I),
    re.compile(r'<link\b[^>]*rel=["\']canonical["\'][^>]*>\s*', re.I),
    re.compile(r'<link\b[^>]*rel=["\']alternate["\'][^>]*type=["\']text/plain["\'][^>]*>\s*', re.I),
    re.compile(r'<script\b[^>]*id=["\']seo-json-ld["\'][^>]*>.*?</script>\s*', re.I | re.S),
    re.compile(r'<script\b[^>]*src=["\'][^"\']*webmcp\.js["\'][^>]*></script>\s*', re.I),
)

WEBMCP_JS = """/* Client-side WebMCP tool registration for dseams Fortran documentation. */
(function () {
  "use strict";
  function detectHost(win) {
    if (!win) return null;
    if (win.navigator && win.navigator.modelContext && typeof win.navigator.modelContext.registerTool === "function") return win.navigator.modelContext;
    if (win.document && win.document.modelContext && typeof win.document.modelContext.registerTool === "function") return win.document.modelContext;
    if (win.toolManager && typeof win.toolManager.registerTool === "function") return win.toolManager;
    return null;
  }
  function resolveRoot(doc, win) {
    var alt = doc && doc.querySelector ? doc.querySelector('link[rel="alternate"][type="text/plain"]') : null;
    if (alt && alt.getAttribute("href")) return alt.getAttribute("href").replace(/[^/]+$/, "");
    return (win && win.location ? win.location.origin + "/" : "/");
  }
  function readOverview(win) {
    var doc = win && win.document;
    var root = resolveRoot(doc, win);
    var desc = doc && doc.querySelector ? doc.querySelector('meta[name="description"]') : null;
    var canon = doc && doc.querySelector ? doc.querySelector('link[rel="canonical"]') : null;
    return {
      project: "dseams Fortran",
      title: doc ? doc.title : "",
      description: (desc && desc.getAttribute("content")) || "",
      canonicalUrl: (canon && canon.getAttribute("href")) || (win && win.location ? win.location.href : ""),
      siteUrl: root,
      repository: "https://github.com/d-SEAMS/dseams-fortran",
      llmsTxtUrl: root + "llms.txt",
      llmsFullTxtUrl: root + "llms-full.txt",
      agentSkillsUrl: root + ".well-known/agent-skills/index.json"
    };
  }
  function parseLlms(text) {
    var out = [], lines = String(text || "").split(/\\r?\\n/);
    for (var i = 0; i < lines.length; i++) {
      var m = lines[i].match(/^\\s*-\\s+\\[([^\\]]+)\\]\\(([^)]+)\\)(?::\\s*(.*))?$/);
      if (m) out.push({ title: m[1].trim(), url: m[2].trim(), summary: (m[3] || "").trim() });
    }
    return out;
  }
  function readSections(win) {
    var doc = win && win.document;
    var c = doc && (doc.querySelector('article, main, [role="main"]') || doc.body);
    if (!c || !c.querySelectorAll) return [];
    var hs = c.querySelectorAll("h1, h2, h3, h4"), base = win.location.href.split("#")[0], out = [];
    for (var i = 0; i < hs.length; i++) {
      var el = hs[i], t = (el.textContent || "").replace(/\\s+/g, " ").trim();
      var id = el.id || (el.closest && el.closest("section[id]") ? el.closest("section[id]").id : "");
      if (t) out.push({ level: Number(el.tagName.slice(1)), id: id, text: t, href: id ? base + "#" + id : base });
    }
    return out;
  }
  function register(win) {
    var host = detectHost(win);
    if (!host) return null;
    var ctrl = typeof AbortController === "function" ? new AbortController() : null;
    var cache = null;
    async function pages() {
      if (cache !== null) return cache;
      try {
        var r = await win.fetch(readOverview(win).llmsTxtUrl);
        cache = r.ok ? parseLlms(await r.text()) : [];
      } catch (_e) { cache = []; }
      return cache;
    }
    var tools = [
      {
        name: "get_documentation_overview",
        description: "Return project metadata, canonical URL, repository, and discovery endpoints for dseams Fortran documentation.",
        inputSchema: { type: "object", properties: {}, additionalProperties: false },
        annotations: { readOnlyHint: true, idempotentHint: true, openWorldHint: false },
        async execute() { return readOverview(win); }
      },
      {
        name: "list_documentation_pages",
        description: "List or search pages indexed in llms.txt by keyword.",
        inputSchema: { type: "object", properties: { query: { type: "string" }, limit: { type: "integer", minimum: 1, maximum: 50 } }, additionalProperties: false },
        annotations: { readOnlyHint: true, idempotentHint: true, openWorldHint: false },
        async execute(args) {
          var q = String((args && args.query) || "").trim().toLowerCase();
          var lim = Math.min(50, Math.max(1, Number(args && args.limit) || 20));
          var all = await pages(), terms = q ? q.split(/\\s+/).filter(Boolean) : [];
          var matched = terms.length ? all.filter(function (p) { var h = (p.title + " " + p.url + " " + p.summary).toLowerCase(); return terms.every(function (t) { return h.indexOf(t) !== -1; }); }) : all;
          return { query: q, total: matched.length, pages: matched.slice(0, lim) };
        }
      },
      {
        name: "get_current_page_sections",
        description: "Return the heading outline of the currently open documentation page.",
        inputSchema: { type: "object", properties: {}, additionalProperties: false },
        annotations: { readOnlyHint: true, idempotentHint: true, openWorldHint: false },
        async execute() { var o = readOverview(win); return { title: o.title, canonicalUrl: o.canonicalUrl, sections: readSections(win) }; }
      }
    ];
    for (var i = 0; i < tools.length; i++) {
      try { ctrl ? host.registerTool(tools[i], { signal: ctrl.signal }) : host.registerTool(tools[i]); } catch (_e) {}
    }
    if (ctrl && win.addEventListener) win.addEventListener("pagehide", function () { ctrl.abort(); }, { once: true });
  }
  if (typeof window !== "undefined") register(window);
})();
"""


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


def rel_root(root: Path, page: Path) -> str:
    depth = len(page.relative_to(root).parts) - 1
    return "../" * depth


def tags(title: str, description: str, page_url: str, version: str, prefix: str = "") -> str:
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
        '<meta name="color-scheme" content="light dark">',
        f'<meta name="description" content="{esc(description)}">',
        f'<link rel="canonical" href="{esc(page_url)}">',
        f'<link rel="alternate" type="text/plain" title="Manual index" href="{esc(urljoin(URL, "llms.txt"))}">',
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
        f'<script defer src="{esc(prefix + "webmcp.js")}"></script>',
    ]
    return "\n".join(values)


def publish_agent_assets(root: Path) -> None:
    (root / "webmcp.js").write_text(WEBMCP_JS, encoding="utf-8")
    if not SECURITY_TXT_SRC.is_file():
        raise RuntimeError(f"missing {SECURITY_TXT_SRC}")
    well_known = root / ".well-known"
    well_known.mkdir(parents=True, exist_ok=True)
    (well_known / "security.txt").write_text(
        SECURITY_TXT_SRC.read_text(encoding="utf-8"), encoding="utf-8"
    )
    skill_dir = well_known / "agent-skills" / SKILL_SLUG
    skill_dir.mkdir(parents=True, exist_ok=True)
    skill_body = (
        f"---\n"
        f"name: {SKILL_SLUG}\n"
        f'description: "Use {NAME} documentation ({URL}) to look up Fortran bindings, tutorials, and API reference for d-SEAMS."\n'
        f"---\n\n"
        f"# {NAME}\n\n"
        f"{DESCRIPTION}.\n\n"
        f"## Discovery Endpoints\n\n"
        f"- Documentation index: {urljoin(URL, 'llms.txt')}\n"
        f"- Full plain-text manual: {urljoin(URL, 'llms-full.txt')}\n"
        f"- Sitemap: {urljoin(URL, 'sitemap.xml')}\n"
        f"- Source repository: {REPOSITORY}\n"
        f"- Citation DOI: {DOI}\n"
    )
    skill_bytes = skill_body.encode("utf-8")
    (skill_dir / "SKILL.md").write_bytes(skill_bytes)
    digest = "sha256:" + hashlib.sha256(skill_bytes).hexdigest()
    index = {
        "$schema": AGENT_SKILLS_SCHEMA,
        "skills": [
            {
                "name": SKILL_SLUG,
                "type": "skill-md",
                "description": DESCRIPTION,
                "url": urljoin(URL, f".well-known/agent-skills/{SKILL_SLUG}/SKILL.md"),
                "digest": digest,
            }
        ],
    }
    (well_known / "agent-skills" / "index.json").write_text(
        json.dumps(index, indent=2) + "\n", encoding="utf-8"
    )


def publish_text_index(root: Path) -> None:
    index_src = REPO_ROOT / "llms.txt"
    if not index_src.is_file():
        raise RuntimeError(f"missing {index_src}")
    index_text = index_src.read_text(encoding="utf-8")
    (root / "llms.txt").write_text(index_text, encoding="utf-8")

    sections = [index_text.strip()]
    readme = REPO_ROOT / "README.md"
    if readme.is_file():
        sections.append(
            "<!-- source: README.md -->\n\n" + readme.read_text(encoding="utf-8").strip()
        )
    docs_dir = REPO_ROOT / "docs"
    for page in sorted(
        p for p in docs_dir.rglob("*")
        if p.is_file()
        and p.suffix in {".rst", ".org"}
        and "_build" not in p.parts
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
            lambda _m, t=title, d=description, u=canonical(root, page), p=rel_root(root, page): (
                tags(t, d, u, version, p) + "\n</head>"
            ),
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
        f"# Documentation index: {urljoin(URL, 'llms.txt')}\n"
        f"# Full documentation: {urljoin(URL, 'llms-full.txt')}\n",
        encoding="utf-8",
    )
    publish_text_index(root)
    publish_agent_assets(root)


def validate(root: Path) -> None:
    root = root.resolve()
    pages = all_pages(root)
    if not pages:
        raise RuntimeError(f"no HTML pages found in {root}")
    titles: set[str] = set()
    descriptions: set[str] = set()
    canonicals: set[str] = set()
    required = {
        ("name", "color-scheme"),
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
    for asset in (
        "llms.txt",
        "llms-full.txt",
        "webmcp.js",
        ".well-known/security.txt",
        ".well-known/agent-skills/index.json",
        f".well-known/agent-skills/{SKILL_SLUG}/SKILL.md",
    ):
        target = root / asset
        if not target.is_file() or target.stat().st_size == 0:
            raise RuntimeError(f"missing {asset}")
    idx = json.loads((root / ".well-known/agent-skills/index.json").read_text(encoding="utf-8"))
    skill_bytes = (root / f".well-known/agent-skills/{SKILL_SLUG}/SKILL.md").read_bytes()
    expected_digest = "sha256:" + hashlib.sha256(skill_bytes).hexdigest()
    if idx.get("skills", [{}])[0].get("digest") != expected_digest:
        raise RuntimeError("agent-skills index.json digest mismatch")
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
