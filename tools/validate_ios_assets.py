#!/usr/bin/env python3
"""Checks the content, translations and configuration bundled with the iOS app."""
import json
import plistlib
import re
from pathlib import Path

REPO = Path(__file__).resolve().parents[1]
APP = REPO / "iosApp"
CONTENT = APP / "Resources/Content"
LANGUAGES = ("pt-BR", "en", "es", "fr")
GUIDES = (
    "o-dom-da-fe", "credo-em-caminho", "sinais-da-graca", "liberdade-e-amor", "escola-da-oracao",
    "a-igreja-viva", "maria-e-o-sim", "conversao-diaria", "esperanca-que-sustenta",
)
PARTS = tuple(f"catecismo-parte-{number}" for number in range(1, 5))


def load(path):
    return json.loads(path.read_text(encoding="utf-8"))


def check_guides():
    portuguese = {guide_id: load(CONTENT / "guides/pt-BR" / f"{guide_id}.json") for guide_id in GUIDES}
    for language in LANGUAGES:
        found = {path.stem for path in (CONTENT / "guides" / language).glob("*.json")}
        assert found == set(GUIDES), f"{language}: guides differ {found ^ set(GUIDES)}"
        for guide_id in GUIDES:
            guide = load(CONTENT / "guides" / language / f"{guide_id}.json")
            where = f"{language}/{guide_id}"
            assert guide["id"] == guide_id, where
            for key in ("title", "category", "description", "context"):
                assert guide[key].strip(), f"{where}: empty {key}"
            assert len(guide["chapters"]) == 6, f"{where}: expected 6 chapters"
            for chapter, original in zip(guide["chapters"], portuguese[guide_id]["chapters"]):
                assert chapter["title"].strip(), where
                assert len(chapter["paragraphs"]) == len(original["paragraphs"]), f"{where}: paragraph count differs from pt-BR"
                assert len(chapter["reflectionQuestions"]) == 2, f"{where}: expected 2 reflection questions"
    # The Portuguese guides are shared with Android; only the reflection questions are iOS extras.
    for guide_id in GUIDES:
        android = REPO / "app/src/main/assets/texts" / f"{guide_id}.json"
        if android.exists():
            def text(document):
                return [(chapter["title"], chapter["paragraphs"]) for chapter in document["chapters"]]
            assert text(load(android)) == text(portuguese[guide_id]), f"Android/iOS text drift: {guide_id}"


def check_catechism():
    numbers = []
    for part in PARTS:
        document = load(CONTENT / "catechism" / f"{part}.json")
        assert document["id"] == part
        assert "diocesedemiracemato.org.br/upload/arquivos/214.pdf" in document["sourceUrl"]
        assert load(REPO / "app/src/main/assets/texts" / f"{part}.json") == document, f"Android/iOS drift: {part}"
        for chapter in document["chapters"]:
            for paragraph in chapter["paragraphs"]:
                match = re.match(r"^(\d{1,4})\. \S", paragraph)
                assert match, f"unnumbered paragraph in {part}: {paragraph[:40]!r}"
                numbers.append(int(match.group(1)))
    assert numbers == list(range(1, 2866)), "Catechism numbering is not exactly §§1–2865"
    metadata = load(CONTENT / "catechism/metadata.json")
    assert set(metadata) == set(LANGUAGES) - {"pt-BR"}
    assert all(set(parts) == set(PARTS) for parts in metadata.values())


def check_prayers():
    books = {language: load(CONTENT / "prayers" / f"{language}.json") for language in LANGUAGES}
    prayer_ids = [prayer["id"] for prayer in books["pt-BR"]["prayers"]]
    for language, book in books.items():
        assert [prayer["id"] for prayer in book["prayers"]] == prayer_ids, f"prayers differ: {language}"
        assert all(prayer["title"] and prayer["paragraphs"] for prayer in book["prayers"])
        assert [item["id"] for item in book["mysteries"]] == ["joyful", "sorrowful", "glorious", "luminous"]
        assert all(len(item["items"]) == 5 for item in book["mysteries"])


def check_strings():
    catalog = load(APP / "Resources/Localizable.xcstrings")
    for key, entry in catalog["strings"].items():
        translations = entry.get("localizations", {})
        assert set(translations) == set(LANGUAGES), f"missing translation for {key!r}"
        placeholders = re.findall(r"%(?:lld|@)", key)
        for language, translation in translations.items():
            value = translation["stringUnit"]["value"]
            assert value.strip() and re.findall(r"%(?:lld|@)", value) == placeholders, f"{language}: bad value for {key!r}"
    # Literals passed to the localization helpers must exist in the catalog.
    for source in (APP / "Sources").rglob("*.swift"):
        text = source.read_text(encoding="utf-8")
        for key in re.findall(r'L10n\.(?:string|format)\(\s*"([^"\\]+)"', text):
            assert key in catalog["strings"], f"{source.name}: {key!r} is not in Localizable.xcstrings"


def check_project():
    project = (APP / "project.yml").read_text(encoding="utf-8")
    assert "PRODUCT_BUNDLE_IDENTIFIER: br.com.CATECISMO.DAIGREJACAToLICA" in project
    assert re.search(r'MARKETING_VERSION: "\d+\.\d+\.\d+"', project)
    assert re.search(r'CURRENT_PROJECT_VERSION: "\d+"', project)
    assert "Resources/Content" in project
    info = plistlib.loads((APP / "Info.plist").read_bytes())
    assert info["CFBundleDisplayName"] == "Catecismo"
    assert info["CFBundleShortVersionString"] == "$(MARKETING_VERSION)"
    assert info["CFBundleVersion"] == "$(CURRENT_PROJECT_VERSION)"
    plistlib.loads((APP / "Resources/PrivacyInfo.xcprivacy").read_bytes())
    assert (APP / "ExportOptions.plist").is_file()
    for source in (APP / "Sources").rglob("*.swift"):
        text = source.read_text(encoding="utf-8")
        assert "Link(destination:" not in text, f"runtime external link found: {source.name}"
        assert "UIApplication.shared.open" not in text, f"runtime URL launch found: {source.name}"


def check_store_metadata():
    limits = {"name": 30, "subtitle": 30, "keywords": 100, "promotional_text": 170, "description": 4000, "release_notes": 4000}
    folders = [path for path in (REPO / "store-kit/metadata").iterdir() if path.is_dir()]
    assert {path.name for path in folders} >= {"pt-BR", "en-US", "es-ES", "fr-FR"}
    for folder in folders:
        for name, limit in limits.items():
            path = folder / f"{name}.txt"
            if path.is_file():
                length = len(path.read_text(encoding="utf-8").strip())
                assert 0 < length <= limit, f"{folder.name}/{name}: {length} characters (limit {limit})"


if __name__ == "__main__":
    check_guides()
    check_catechism()
    check_prayers()
    check_strings()
    check_project()
    check_store_metadata()
    print("iOS resources OK: 9 guias e 12 orações em 4 idiomas, Catecismo §§1–2865")
