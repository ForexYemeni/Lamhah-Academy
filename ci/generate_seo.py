#!/usr/bin/env python3
"""
Dynamic SEO & Sitemap Engine for Lamhah Academy (https://lamhah-academy.vercel.app).

Automatically discovers and synchronizes all public, indexable pages:
  1. Homepage (/)
  2. Public static pages in web/*.html (e.g., about.html, privacy.html, paths.html)
  3. Public guides/articles/specialties in web/guides/, web/articles/, web/specialties/
  4. All published regular courses from Supabase (public.courses, status=published)
  5. All published interactive courses from Supabase (public.interactive_courses, is_published=true)
  6. Medical simulation centers

Never includes private/authenticated routes (login, admin, dashboard, payments, user profiles).
Runs automatically during Vercel & GitHub Actions builds.
"""
import html
import json
import os
import re
import sys
import urllib.request
from datetime import datetime, timezone
from pathlib import Path
from typing import Dict, Iterable, List, Optional, Tuple

BASE_URL = "https://lamhah-academy.vercel.app"
APP_CORE_PATH = Path("lib/core/app_core.dart")
WEB_DIR = Path("web")
COURSES_DIR = WEB_DIR / "courses"
SITEMAP_PATH = WEB_DIR / "sitemap.xml"

# Public subdirectories auto-discovered if present under web/
PUBLIC_SUBDIRS = ("guides", "articles", "specialties")

# Strict privacy/system denylist — never indexed in sitemap.xml
EXCLUDED_FILENAME_PREFIXES = (
    "google",
    "login",
    "register",
    "signup",
    "auth",
    "admin",
    "dashboard",
    "profile",
    "account",
    "payment",
    "receipt",
    "checkout",
    "private",
    "staff",
    "student",
    "instructor",
    "404",
    "500",
)
EXCLUDED_EXACT_FILES = {"index.html"}

DEFAULT_SIMULATION_CENTERS = [
    {
        "id": "lamhah-virtual-hospital",
        "slug": "lamhah-virtual-hospital",
        "title": "مستشفى لمحة التفاعلي المتكامل — LAMHAH VIRTUAL HOSPITAL",
        "description": "أكبر منظومة محاكاة طبية تفاعلية في أكاديمية لمحة: 12 قسماً طبياً مترابطاً (ER, ICU, CCU, PICU, NICU, OR, التخدير، المختبر، الأشعة، التنويم، الصيدلية، الأمراض المعدية).",
        "level": "محاكاة طبية متقدمة",
    },
    {
        "id": "lamhah-emergency-center",
        "slug": "lamhah-emergency-center",
        "title": "مركز لمحة المتقدم للإنعاش والطوارئ — LAMHAH EMERGENCY CENTER",
        "description": "غرفة طوارئ وإنعاش تفاعلية بـ 14 حالة سريرية عبر 7 مجموعات، شاشة مراقبة حية مع ECG وGCS، مختبر، أشعة EFAST/CT/CXR، ومساعد LAMHAH CLINICAL AI.",
        "level": "محاكاة الطوارئ والإنعاش",
    },
    {
        "id": "lamhah-icu-simulation",
        "slug": "lamhah-icu-simulation",
        "title": "مركز لمحة لمحاكاة العناية المركزة — LAMHAH ICU SIMULATION CENTER",
        "description": "غرفة عناية مركزة تفاعلية بمريض حرج، جهاز مراقبة حي ECG، جهاز تنفس صناعي، مختبر ABG، وتقييم ABCDE عبر 12 سيناريو سريري.",
        "level": "محاكاة العناية المركزة",
    },
    {
        "id": "lamhah-clinical-cases",
        "slug": "lamhah-clinical-cases",
        "title": "محاكي الحالات السريرية العالمي — Clinical Cases Simulator",
        "description": "50 حالة سريرية فريدة عبر 10 تخصصات طبية مع جهاز مراقبة حي ECG+Pleth، تشخيص تفريقي، وأدوية بالجرعات.",
        "level": "محاكاة التخصصات الطبية",
    },
]


def read_supabase_config(app_core_path: Path = APP_CORE_PATH) -> Tuple[str, str]:
    text = app_core_path.read_text(encoding="utf-8")
    url_m = re.search(r"const\s+supabaseUrl\s*=\s*'([^']+)'", text)
    key_m = re.search(r"const\s+supabaseKey\s*=\s*'([^']+)'", text)
    if not url_m or not key_m:
        raise RuntimeError("Could not extract supabaseUrl/supabaseKey from lib/core/app_core.dart")
    return url_m.group(1).rstrip("/"), key_m.group(1)


def _fetch_json(url: str, sb_key: str) -> List[dict]:
    req = urllib.request.Request(
        url,
        headers={
            "apikey": sb_key,
            "Authorization": f"Bearer {sb_key}",
            "Accept": "application/json",
        },
    )
    with urllib.request.urlopen(req, timeout=20) as resp:
        return json.loads(resp.read().decode("utf-8"))


def fetch_published_courses(sb_url: str, sb_key: str) -> List[dict]:
    endpoint = (
        f"{sb_url}/rest/v1/courses"
        "?select=id,slug,title,description,level,updated_at,created_at"
        "&status=eq.published"
        "&order=created_at.asc"
    )
    return _fetch_json(endpoint, sb_key)


def fetch_published_interactive_courses(sb_url: str, sb_key: str) -> List[dict]:
    endpoint = (
        f"{sb_url}/rest/v1/interactive_courses"
        "?select=id,slug,title,subtitle,category,updated_at,created_at"
        "&is_published=eq.true"
        "&order=created_at.asc"
    )
    rows = _fetch_json(endpoint, sb_key)
    out = []
    for r in rows:
        out.append({
            "id": r.get("id", ""),
            "slug": r.get("slug", ""),
            "title": r.get("title", ""),
            "description": r.get("subtitle") or r.get("title") or "",
            "level": r.get("category") or "دورة طبية تفاعلية",
            "updated_at": r.get("updated_at") or r.get("created_at") or "",
        })
    return out


def level_ar(level: str) -> str:
    return {
        "beginner": "مبتدئ",
        "intermediate": "متوسط",
        "advanced": "متقدم",
    }.get((level or "").lower(), level or "شامل")


def safe_date(ts: Optional[str], fallback: Optional[str] = None) -> str:
    if ts and len(ts) >= 10 and re.match(r"^\d{4}-\d{2}-\d{2}", ts):
        return ts[:10]
    return fallback or datetime.now(timezone.utc).strftime("%Y-%m-%d")


def is_public_html_file(filename: str) -> bool:
    name = filename.lower()
    if not name.endswith(".html"):
        return False
    if name in EXCLUDED_EXACT_FILES:
        return False
    for prefix in EXCLUDED_FILENAME_PREFIXES:
        if name.startswith(prefix):
            return False
    return True


def is_valid_slug(slug: str) -> bool:
    if not slug or "/" in slug or "\\" in slug or ".." in slug:
        return False
    low = slug.lower()
    for prefix in EXCLUDED_FILENAME_PREFIXES:
        if low == prefix or low.startswith(f"{prefix}-") or low.startswith(f"{prefix}_"):
            return False
    return True


def render_course_html(course: dict, base_url: str = BASE_URL) -> str:
    slug = (course.get("slug") or course.get("id") or "").strip()
    title = (course.get("title") or "دورة طبية في أكاديمية لمحة").strip()
    raw_desc = (course.get("description") or title).strip()
    short_desc = " ".join(raw_desc.split())[:280]
    lvl = level_ar(course.get("level") or "")
    page_url = f"{base_url}/courses/{slug}.html"
    app_url = f"{base_url}/course/{slug}"

    ld = {
        "@context": "https://schema.org",
        "@type": "Course",
        "name": title,
        "description": short_desc,
        "inLanguage": "ar",
        "url": app_url,
        "provider": {
            "@type": "EducationalOrganization",
            "@id": f"{base_url}/#organization",
            "name": "أكاديمية لمحة الطبية",
            "alternateName": ["Lamhah Medical Academy", "LMA"],
            "url": f"{base_url}/",
        },
    }

    return f"""<!DOCTYPE html>
<html lang="ar" dir="rtl">
<head>
  <meta charset="UTF-8">
  <meta name="viewport" content="width=device-width, initial-scale=1.0">
  <title>{html.escape(title)} | أكاديمية لمحة الطبية (LMA)</title>
  <meta name="description" content="{html.escape(short_desc)}">
  <meta name="robots" content="index, follow">
  <link rel="canonical" href="{page_url}">

  <meta property="og:type" content="website">
  <meta property="og:locale" content="ar_AR">
  <meta property="og:site_name" content="أكاديمية لمحة الطبية">
  <meta property="og:title" content="{html.escape(title)}">
  <meta property="og:description" content="{html.escape(short_desc)}">
  <meta property="og:url" content="{page_url}">
  <meta property="og:image" content="{base_url}/lamhah_logo.jpg">

  <meta name="twitter:card" content="summary_large_image">
  <meta name="twitter:title" content="{html.escape(title)}">
  <meta name="twitter:description" content="{html.escape(short_desc)}">
  <meta name="twitter:image" content="{base_url}/lamhah_logo.jpg">

  <script type="application/ld+json">{json.dumps(ld, ensure_ascii=False)}</script>

  <style>
    body {{ margin: 0; font-family: 'Segoe UI', Tahoma, Arial, sans-serif; background: #f5f7fb; color: #0b1f3a; line-height: 1.8; }}
    .wrap {{ max-width: 780px; margin: 40px auto; padding: 0 20px; }}
    .card {{ background: #ffffff; border-radius: 18px; padding: 36px 32px; box-shadow: 0 12px 32px rgba(11, 31, 58, 0.08); border-top: 6px solid #d4af37; }}
    .brand {{ display: flex; align-items: center; gap: 12px; margin-bottom: 18px; }}
    .brand img {{ width: 48px; height: 48px; border-radius: 10px; object-fit: cover; }}
    .brand span {{ font-weight: 700; font-size: 16px; color: #0b1f3a; }}
    h1 {{ margin: 0 0 14px; font-size: 26px; color: #0b1f3a; }}
    .badges {{ display: flex; flex-wrap: wrap; gap: 10px; margin: 14px 0 20px; }}
    .badge {{ background: #eef3fa; color: #0b1f3a; padding: 6px 14px; border-radius: 999px; font-size: 13px; font-weight: 600; }}
    .desc {{ font-size: 16px; color: #24344d; margin-bottom: 28px; white-space: pre-line; }}
    .actions {{ display: flex; flex-wrap: wrap; gap: 12px; }}
    .btn-primary {{ display: inline-block; background: #0b1f3a; color: #ffffff; text-decoration: none; padding: 14px 28px; border-radius: 12px; font-weight: 700; font-size: 16px; }}
    .btn-secondary {{ display: inline-block; background: #eef3fa; color: #0b1f3a; text-decoration: none; padding: 14px 22px; border-radius: 12px; font-weight: 600; font-size: 15px; }}
  </style>
</head>
<body>
  <main class="wrap">
    <article class="card">
      <div class="brand">
        <img src="{base_url}/lamhah_logo.jpg" alt="شعار أكاديمية لمحة الطبية">
        <span>أكاديمية لمحة الطبية — كل معرفة تبدأ بـ لمحة</span>
      </div>
      <h1>{html.escape(title)}</h1>
      <div class="badges">
        <span class="badge">المستوى: {html.escape(lvl)}</span>
        <span class="badge">أكاديمية لمحة للتعليم الطبي</span>
      </div>
      <p class="desc">{html.escape(short_desc)}</p>
      <div class="actions">
        <a class="btn-primary" href="{app_url}">افتح الدورة الآن في أكاديمية لمحة</a>
        <a class="btn-secondary" href="{base_url}/">تصفح جميع الدورات</a>
      </div>
    </article>
  </main>
</body>
</html>
"""


def _url_xml(loc: str, lastmod: str, changefreq: str, priority: str) -> str:
    return (
        "  <url>\n"
        f"    <loc>{html.escape(loc)}</loc>\n"
        f"    <lastmod>{lastmod}</lastmod>\n"
        f"    <changefreq>{changefreq}</changefreq>\n"
        f"    <priority>{priority}</priority>\n"
        "  </url>"
    )


def build_seo_and_sitemap(
    items: Iterable[dict],
    web_dir: Path = WEB_DIR,
    base_url: str = BASE_URL,
    prune_removed: bool = True,
    today: Optional[str] = None,
) -> Dict[str, int]:
    """Generate course SEO HTML pages and a clean, deduplicated sitemap.xml."""
    today = today or datetime.now(timezone.utc).strftime("%Y-%m-%d")
    courses_dir = web_dir / "courses"
    courses_dir.mkdir(parents=True, exist_ok=True)
    sitemap_path = web_dir / "sitemap.xml"

    entries: List[str] = []
    seen_urls = set()

    def add_url(loc: str, lastmod: str, changefreq: str, priority: str):
        if loc in seen_urls:
            return
        seen_urls.add(loc)
        entries.append(_url_xml(loc, lastmod, changefreq, priority))

    # 1. Homepage
    add_url(f"{base_url}/", today, "weekly", "1.0")

    # 2. Auto-discover public static HTML pages in web/
    for p in sorted(web_dir.glob("*.html")):
        if is_public_html_file(p.name):
            mtime = datetime.fromtimestamp(p.stat().st_mtime, tz=timezone.utc).strftime("%Y-%m-%d")
            add_url(f"{base_url}/{p.name}", mtime, "monthly", "0.7")

    # 3. Generate SEO pages for published courses, interactive courses & simulations
    active_course_files = set()
    generated_courses = 0
    for c in items:
        slug = (c.get("slug") or c.get("id") or "").strip()
        if not is_valid_slug(slug):
            continue
        filename = f"{slug}.html"
        if filename in active_course_files:
            continue
        active_course_files.add(filename)
        out_file = courses_dir / filename
        try:
            out_file.write_text(render_course_html(c, base_url=base_url), encoding="utf-8")
        except OSError:
            continue
        if not (out_file.exists() and out_file.stat().st_size > 0):
            continue
        lastmod = safe_date(c.get("updated_at") or c.get("created_at"), fallback=today)
        add_url(f"{base_url}/courses/{filename}", lastmod, "weekly", "0.9")
        generated_courses += 1

    # Prune unpublished / renamed course HTML files when full sync succeeded
    pruned = 0
    if prune_removed:
        for existing in list(courses_dir.glob("*.html")):
            if existing.name not in active_course_files:
                existing.unlink()
                pruned += 1

    # 4. Auto-discover public subdirectories (guides, articles, specialties)
    for sub in PUBLIC_SUBDIRS:
        sub_dir = web_dir / sub
        if not sub_dir.is_dir():
            continue
        for p in sorted(sub_dir.glob("*.html")):
            if is_public_html_file(p.name):
                mtime = datetime.fromtimestamp(p.stat().st_mtime, tz=timezone.utc).strftime("%Y-%m-%d")
                add_url(f"{base_url}/{sub}/{p.name}", mtime, "monthly", "0.8")

    sitemap_xml = (
        '<?xml version="1.0" encoding="UTF-8"?>\n'
        '<urlset xmlns="http://www.sitemaps.org/schemas/sitemap/0.9">\n'
        + "\n".join(entries)
        + "\n</urlset>\n"
    )
    sitemap_path.write_text(sitemap_xml, encoding="utf-8")

    return {
        "generated_courses": generated_courses,
        "pruned_courses": pruned,
        "total_urls": len(seen_urls),
    }


def main() -> int:
    try:
        sb_url, sb_key = read_supabase_config()
        courses = fetch_published_courses(sb_url, sb_key)
    except Exception as exc:
        print(f"[SEO] Note: could not fetch live courses from Supabase ({exc}); keeping existing static SEO files.")
        return 0

    if not courses:
        print("[SEO] Warning: 0 published courses returned; keeping existing static SEO files.")
        return 0

    interactive: List[dict] = []
    try:
        interactive = fetch_published_interactive_courses(sb_url, sb_key)
    except Exception as exc:
        print(f"[SEO] Note: could not fetch interactive_courses ({exc})")

    stats = build_seo_and_sitemap(
        items=list(courses) + interactive + DEFAULT_SIMULATION_CENTERS,
        web_dir=WEB_DIR,
        base_url=BASE_URL,
        prune_removed=True,
    )
    print(
        f"[SEO] Synced {stats['generated_courses']} SEO pages "
        f"(pruned {stats['pruned_courses']}) -> {stats['total_urls']} URLs in web/sitemap.xml."
    )
    return 0


if __name__ == "__main__":
    sys.exit(main())
