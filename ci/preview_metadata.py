#!/usr/bin/env python3
"""Keep Firebase Preview metadata on Preview without changing production SEO."""

import argparse
import hashlib
import json
from pathlib import Path
import re


OFFICIAL_ORIGIN = "https://lamhah-academy.vercel.app"
LEGACY_OFFICIAL_ORIGIN = "https://lamhaacademy.web.app"
OFFICIAL_ORIGINS = (OFFICIAL_ORIGIN, LEGACY_OFFICIAL_ORIGIN)
PREVIEW_ORIGIN = "https://lamhaacademy--preview-ci-xrh7s5cx.web.app"


def _replace_official_origins(text: str) -> str:
    for origin in OFFICIAL_ORIGINS:
        text = text.replace(origin, PREVIEW_ORIGIN)
    return text


def preview_metadata(html: str) -> str:
    def patch_tag(match: re.Match[str]) -> str:
        tag = match.group(0)
        if re.search(r'\brel=["\']canonical["\']', tag, re.I) or re.search(
            r'\bproperty=["\']og:(?:url|image)["\']|\bname=["\']twitter:image["\']',
            tag,
            re.I,
        ):
            return _replace_official_origins(tag)
        if re.search(r'\bname=["\']robots["\']', tag, re.I):
            return re.sub(r'(\bcontent=["\'])[^"\']*', r'\1noindex, nofollow', tag, flags=re.I)
        return tag

    html = re.sub(r'<(?:link|meta)\b[^>]*>', patch_tag, html, flags=re.I)
    html = re.sub(
        r'(<script\b(?=[^>]*type=["\']application/ld\+json["\'])[^>]*>)(.*?)(</script>)',
        lambda match: match.group(1) + _replace_official_origins(match.group(2)) + match.group(3),
        html,
        flags=re.I | re.S,
    )
    if not re.search(r'<link\b(?=[^>]*rel=["\']canonical["\'])[^>]*href=["\']' + re.escape(PREVIEW_ORIGIN) + r'/["\']', html, re.I):
        raise ValueError('Preview canonical URL was not set')
    if not re.search(r'<meta\b(?=[^>]*property=["\']og:url["\'])[^>]*content=["\']' + re.escape(PREVIEW_ORIGIN) + r'/["\']', html, re.I):
        raise ValueError('Preview Open Graph URL was not set')
    return html


def main() -> None:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('index', type=Path)
    parser.add_argument('--manifest', type=Path)
    args = parser.parse_args()

    original = args.index.read_text(encoding='utf-8')
    patched = preview_metadata(original)
    if patched != original:
        args.index.write_text(patched, encoding='utf-8')

    if args.manifest and args.manifest.exists():
        data = json.loads(args.manifest.read_text(encoding='utf-8'))
        raw = args.index.read_bytes()
        entry = data.setdefault('files', {}).setdefault('index.html', {})
        entry.update(bytes=len(raw), sha256=hashlib.sha256(raw).hexdigest())
        args.manifest.write_text(json.dumps(data, indent=2) + '\n', encoding='utf-8')


if __name__ == '__main__':
    main()
