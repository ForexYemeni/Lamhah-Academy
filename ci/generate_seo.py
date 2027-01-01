#!/usr/bin/env python3
"""
Automatically fetches all published courses from Supabase and generates:
  - web/sitemap.xml
  - web/courses/<slug>.html (SEO landing pages with JSON-LD Course Schema & Open Graph)

Runs automatically during CI web builds so any newly published course or
renamed course is reflected in Google Search automatically.
"""
import html
import json
import os
import re
import sys
import urllib.request
from datetime import datetime, timezone
from pathlib import Path

BASE_URL = "https://lamhah-academy.vercel.app"
APP_CORE_PATH = Path("lib/core/app_core.dart")
COURSES_DIR = Path("web/courses")
SITEMAP_PATH = Path("web/sitemap.xml")


def read_supabase_config():
    text = APP_CORE_PATH.read_text(encoding="utf-8")
    url_m = re.search(r"const\s+supabaseUrl\s*=\s*'([^']+)'", text)
    key_m = re.search(r"const\s+supabaseKey\s*=\s*'([^']+)'", text)
    if not url_m or not key_m:
        raise RuntimeError("Could not extract supabaseUrl/supabaseKey from lib/core/app_core.dart")
    return url_m.group(1).rstrip("/"), key_m.group(1)


def fetch_published_courses(sb_url: str, sb_key: str):
    endpoint = (
        f"{sb_url}/rest/v1/courses"
        "?select=id,slug,title,description,level,updated_at,created_at"
        "&status=eq.published"
        "&order=created_at.asc"
    )
    req = urllib.request.Request(
        endpoint,
        headers={
            "apikey": sb_key,
            "Authorization": f"Bearer {sb_key}",
            "Accept": "application/json",
        },
    )
    with urllib.request.urlopen(req, timeout=20) as resp:
        return json.loads(resp.read().decode("utf-8"))


def level_ar(level: str) -> str:
    return {
        "beginner": "مبتدئ",
        "intermediate": "متوسط",
        "advanced": "متقدم",
    }.get((level or "").lower(), "شامل")


def safe_date(ts: str) -> str:
    if ts and len(ts) >= 10:
        return ts[:10]
    return datetime.now(timezone.utc).strftime("%Y-%m-%d")


def render_course_html(course: dict) -> str:
    slug = (course.get("slug") or course.get("id") or "").strip()
    title = (course.get("title") or "دورة طبية في أكاديمية لمحة").strip()
    raw_desc = (course.get("description") or title).strip()
    short_desc = " ".join(raw_desc.split())[:280]
    lvl = level_ar(course.get("level") or "")
    page_url = f"{BASE_URL}/courses/{slug}.html"
    app_url = f"{BASE_URL}/course/{slug}"

    ld = {
        "@context": "https://schema.org",
        "@type": "Course",
        "name": title,
        "description": short_desc,
        "inLanguage": "ar",
        "url": app_url,
        "provider": {
            "@type": "Organization",
            "name": "أكاديمية لمحة — Lamhah Academy",
            "sameAs": BASE_URL,
        },
    }

    return f"""<!DOCTYPE html>
<html lang="ar" dir="rtl">
<head>
  <meta charset="UTF-8">
  <meta name="viewport" content="width=device-width, initial-scale=1.0">
  <title>{html.escape(title)} | أكاديمية لمحة</title>
  <meta name="description" content="{html.escape(short_desc)}">
  <meta name="robots" content="index, follow">
  <link rel="canonical" href="{page_url}">

  <meta property="og:type" content="website">
  <meta property="og:locale" content="ar_AR">
  <meta property="og:site_name" content="أكاديمية لمحة">
  <meta property="og:title" content="{html.escape(title)}">
  <meta property="og:description" content="{html.escape(short_desc)}">
  <meta property="og:url" content="{page_url}">
  <meta property="og:image" content="{BASE_URL}/lamhah_logo.jpg">

  <meta name="twitter:card" content="summary_large_image">
  <meta name="twitter:title" content="{html.escape(title)}">
  <meta name="twitter:description" content="{html.escape(short_desc)}">
  <meta name="twitter:image" content="{BASE_URL}/lamhah_logo.jpg">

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
        <img src="{BASE_URL}/lamhah_logo.jpg" alt="شعار أكاديمية لمحة">
        <span>أكاديمية لمحة — تعلّم اليوم… واصنع مستقبلك</span>
      </div>
      <h1>{html.escape(title)}</h1>
      <div class="badges">
        <span class="badge">المستوى: {html.escape(lvl)}</span>
        <span class="badge">أكاديمية لمحة للتعليم الطبي</span>
      </div>
      <p class="desc">{html.escape(short_desc)}</p>
      <div class="actions">
        <a class="btn-primary" href="{app_url}">افتح الدورة الآن في أكاديمية لمحة</a>
        <a class="btn-secondary" href="{BASE_URL}/">تصفح جميع الدورات</a>
      </div>
    </article>
  </main>
</body>
</html>
"""


def main():
    try:
        sb_url, sb_key = read_supabase_config()
        courses = fetch_published_courses(sb_url, sb_key)
    except Exception as exc:
        print(f"[SEO] Warning: could not fetch courses from Supabase ({exc}); keeping existing static SEO files.")
        return 0

    if not courses:
        print("[SEO] Warning: 0 published courses returned; keeping existing static SEO files.")
        return 0

    COURSES_DIR.mkdir(parents=True, exist_ok=True)
    today = datetime.now(timezone.utc).strftime("%Y-%m-%d")

    sitemap_entries = [
        f"""  <url>
    <loc>{BASE_URL}/</loc>
    <lastmod>{today}</lastmod>
    <changefreq>weekly</changefreq>
    <priority>1.0</priority>
  </url>"""
    ]
    for static_page in ("about.html", "privacy.html"):
        if (Path("web") / static_page).exists():
            sitemap_entries.append(
                f"""  <url>
    <loc>{BASE_URL}/{static_page}</loc>
    <lastmod>{today}</lastmod>
    <changefreq>monthly</changefreq>
    <priority>0.6</priority>
  </url>"""
            )

    # Also fetch published interactive courses & include major medical simulation centers
    extra_items = []
    try:
        ic_url = (
            f"{sb_url}/rest/v1/interactive_courses"
            "?select=id,slug,title,subtitle,category,updated_at,created_at"
            "&is_published=eq.true"
        )
        req = urllib.request.Request(
            ic_url,
            headers={"apikey": sb_key, "Authorization": f"Bearer {sb_key}"},
        )
        with urllib.request.urlopen(req, timeout=20) as resp:
            ic_rows = json.loads(resp.read().decode("utf-8"))
        for r in ic_rows:
            extra_items.append({
                "id": r.get("id", ""),
                "slug": r.get("slug", ""),
                "title": r.get("title", ""),
                "description": r.get("subtitle") or r.get("title") or "",
                "level": r.get("category") or "دورة طبية تفاعلية",
                "updated_at": r.get("updated_at") or r.get("created_at") or today,
            })
    except Exception as exc:
        print(f"[SEO] Note: could not fetch interactive_courses ({exc})")

    extra_items.extend([
        {
            "id": "lamhah-virtual-hospital",
            "slug": "lamhah-virtual-hospital",
            "title": "مستشفى لمحة التفاعلي المتكامل — LAMHAH VIRTUAL HOSPITAL",
            "description": "أكبر منظومة محاكاة طبية تفاعلية في أكاديمية لمحة: 12 قسماً طبياً مترابطاً (ER, ICU, CCU, PICU, NICU, OR, التخدير، المختبر، الأشعة، التنويم، الصيدلية، الأمراض المعدية) مع خرائط الفرز والمسارات ورحلة المريض بين الأقسام.",
            "level": "محاكاة طبية متقدمة",
            "updated_at": today,
        },
        {
            "id": "lamhah-emergency-center",
            "slug": "lamhah-emergency-center",
            "title": "مركز لمحة المتقدم للإنعاش والطوارئ — LAMHAH EMERGENCY CENTER",
            "description": "غرفة طوارئ وإنعاش تفاعلية بـ 14 حالة سريرية عبر 7 مجموعات، شاشة مراقبة حية مع ECG وGCS، مختبر، أشعة EFAST/CT/CXR، ومساعد LAMHAH CLINICAL AI.",
            "level": "محاكاة الطوارئ والإنعاش",
            "updated_at": today,
        },
        {
            "id": "lamhah-icu-simulation",
            "slug": "lamhah-icu-simulation",
            "title": "مركز لمحة لمحاكاة العناية المركزة — LAMHAH ICU SIMULATION CENTER",
            "description": "غرفة عناية مركزة تفاعلية بمريض حرج، جهاز مراقبة حي ECG، جهاز تنفس صناعي، مختبر ABG، وتقييم ABCDE عبر 12 سيناريو سريري.",
            "level": "محاكاة العناية المركزة",
            "updated_at": today,
        },
        {
            "id": "lamhah-clinical-cases",
            "slug": "lamhah-clinical-cases",
            "title": "محاكي الحالات السريرية العالمي — Clinical Cases Simulator",
            "description": "50 حالة سريرية فريدة عبر 10 تخصصات طبية مع جهاز مراقبة حي ECG+Pleth، تشخيص تفريقي، وأدوية بالجرعات.",
            "level": "محاكاة التخصصات الطبية",
            "updated_at": today,
        },
    ])

    seen_slugs = set()
    generated = 0
    for c in list(courses) + extra_items:
        slug = (c.get("slug") or c.get("id") or "").strip()
        if not slug or "/" in slug or slug in seen_slugs:
            continue
        seen_slugs.add(slug)
        out_file = COURSES_DIR / f"{slug}.html"
        out_file.write_text(render_course_html(c), encoding="utf-8")
        lastmod = safe_date(c.get("updated_at") or c.get("created_at") or today)
        sitemap_entries.append(
            f"""  <url>
    <loc>{BASE_URL}/courses/{slug}.html</loc>
    <lastmod>{lastmod}</lastmod>
    <changefreq>weekly</changefreq>
    <priority>0.9</priority>
  </url>"""
        )
        if (Path("web/guides") / f"{slug}.html").exists():
            sitemap_entries.append(
                f"""  <url>
    <loc>{BASE_URL}/guides/{slug}.html</loc>
    <lastmod>{lastmod}</lastmod>
    <changefreq>monthly</changefreq>
    <priority>0.8</priority>
  </url>"""
            )
        generated += 1

    sitemap_xml = (
        '<?xml version="1.0" encoding="UTF-8"?>\n'
        '<urlset xmlns="http://www.sitemaps.org/schemas/sitemap/0.9">\n'
        + "\n".join(sitemap_entries)
        + "\n</urlset>\n"
    )
    SITEMAP_PATH.write_text(sitemap_xml, encoding="utf-8")
    print(f"[SEO] Generated {generated} course SEO pages + updated web/sitemap.xml.")
    return 0


if __name__ == "__main__":
    sys.exit(main())
