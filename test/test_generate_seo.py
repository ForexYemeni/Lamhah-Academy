import sys
import tempfile
import unittest
import xml.etree.ElementTree as ET
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent.parent / "ci"))
import generate_seo as seo

NS = {"sm": "http://www.sitemaps.org/schemas/sitemap/0.9"}


def parse_locs(sitemap_path: Path):
    root = ET.fromstring(sitemap_path.read_text(encoding="utf-8"))
    return [el.text for el in root.findall("sm:url/sm:loc", NS)]


class DynamicSitemapTests(unittest.TestCase):
    def setUp(self):
        self.tmp = tempfile.TemporaryDirectory()
        self.web_dir = Path(self.tmp.name)
        (self.web_dir / "index.html").write_text("<html></html>", encoding="utf-8")
        (self.web_dir / "about.html").write_text("<html>about</html>", encoding="utf-8")
        (self.web_dir / "privacy.html").write_text("<html>privacy</html>", encoding="utf-8")
        # Private/system files that MUST be excluded
        (self.web_dir / "google2e55d7f5507a4fc3.html").write_text("verify", encoding="utf-8")
        (self.web_dir / "login.html").write_text("login", encoding="utf-8")
        (self.web_dir / "admin-panel.html").write_text("admin", encoding="utf-8")
        (self.web_dir / "dashboard.html").write_text("dashboard", encoding="utf-8")

    def tearDown(self):
        self.tmp.cleanup()

    def test_1_new_course_added_appears_in_sitemap(self):
        items = [{"slug": "new-cardiology-course", "title": "طب القلب", "description": "دورة قلب", "updated_at": "2026-12-30"}]
        seo.build_seo_and_sitemap(items, web_dir=self.web_dir)
        locs = parse_locs(self.web_dir / "sitemap.xml")
        self.assertIn(f"{seo.BASE_URL}/courses/new-cardiology-course.html", locs)
        self.assertTrue((self.web_dir / "courses/new-cardiology-course.html").exists())

    def test_2_new_simulation_added_appears_in_sitemap(self):
        items = [{"slug": "nicu-virtual-sim", "title": "محاكي NICU", "description": "محاكاة", "updated_at": "2026-12-30"}]
        seo.build_seo_and_sitemap(items, web_dir=self.web_dir)
        locs = parse_locs(self.web_dir / "sitemap.xml")
        self.assertIn(f"{seo.BASE_URL}/courses/nicu-virtual-sim.html", locs)

    def test_3_unpublishing_course_removes_from_sitemap_and_prunes_file(self):
        seo.build_seo_and_sitemap([{"slug": "temp-course", "title": "مؤقت"}], web_dir=self.web_dir)
        self.assertTrue((self.web_dir / "courses/temp-course.html").exists())
        seo.build_seo_and_sitemap([], web_dir=self.web_dir, prune_removed=True)
        locs = parse_locs(self.web_dir / "sitemap.xml")
        self.assertNotIn(f"{seo.BASE_URL}/courses/temp-course.html", locs)
        self.assertFalse((self.web_dir / "courses/temp-course.html").exists())

    def test_4_slug_rename_updates_url_and_removes_old(self):
        seo.build_seo_and_sitemap([{"slug": "old-slug", "title": "دورة"}], web_dir=self.web_dir)
        seo.build_seo_and_sitemap([{"slug": "new-slug", "title": "دورة"}], web_dir=self.web_dir)
        locs = parse_locs(self.web_dir / "sitemap.xml")
        self.assertIn(f"{seo.BASE_URL}/courses/new-slug.html", locs)
        self.assertNotIn(f"{seo.BASE_URL}/courses/old-slug.html", locs)

    def test_5_no_duplicate_urls(self):
        items = [{"slug": "dup-course", "title": "أ"}, {"slug": "dup-course", "title": "ب"}]
        seo.build_seo_and_sitemap(items, web_dir=self.web_dir)
        locs = parse_locs(self.web_dir / "sitemap.xml")
        self.assertEqual(len(locs), len(set(locs)))

    def test_6_no_broken_links_every_url_maps_to_real_file(self):
        items = [{"slug": "real-course", "title": "دورة حقيقية"}]
        seo.build_seo_and_sitemap(items, web_dir=self.web_dir)
        for loc in parse_locs(self.web_dir / "sitemap.xml"):
            rel = loc.replace(f"{seo.BASE_URL}/", "")
            target = self.web_dir / ("index.html" if rel == "" else rel)
            self.assertTrue(target.exists(), f"Missing file for {loc}")

    def test_7_private_and_system_pages_excluded(self):
        items = [
            {"slug": "admin-secret", "title": "إدارة"},
            {"slug": "payment-receipt", "title": "دفع"},
            {"slug": "public-nursing", "title": "تمريض"},
        ]
        seo.build_seo_and_sitemap(items, web_dir=self.web_dir)
        locs = parse_locs(self.web_dir / "sitemap.xml")
        joined = "\n".join(locs)
        for forbidden in ("login", "admin", "dashboard", "payment", "google2e55"):
            self.assertNotIn(forbidden, joined)
        self.assertIn(f"{seo.BASE_URL}/courses/public-nursing.html", locs)

    def test_8_valid_xml_canonical_and_no_old_domain(self):
        seo.build_seo_and_sitemap([{"slug": "ecg-v2", "title": "ECG"}], web_dir=self.web_dir)
        page = (self.web_dir / "courses/ecg-v2.html").read_text(encoding="utf-8")
        self.assertIn(f'<link rel="canonical" href="{seo.BASE_URL}/courses/ecg-v2.html">', page)
        self.assertNotIn("lamhaacademy.web.app", page)


if __name__ == "__main__":
    unittest.main(verbosity=2)
