# Catecismo iOS App

Independent and unofficial SwiftUI app (iPhone and iPad, iOS 17+), fully offline:

- nine authored faith guides with reflection questions, in Portuguese (Brazil), English, Spanish and French;
- twelve traditional prayers and a guided Rosary in the same four languages;
- the Catechism of the Catholic Church, §§1–2865, in the Portuguese edition only (part titles are translated);
- narration, search, favorites, quotes, reading progress, light and dark appearance.

Bundle identifier: `br.com.CATECISMO.DAIGREJACAToLICA`. The version lives in `project.yml`.

## Layout

| Folder | Contents |
|---|---|
| `Sources/App` | entry point, navigation (`RootView`, `Route`) |
| `Sources/Design` | theme, shared components, language and localization helpers |
| `Sources/Library` | models, content loading, search, progress, Rosary and daily content |
| `Sources/Features` | one file per screen |
| `Sources/Audio` | narration |
| `Resources/Content` | bundled texts, one folder per language |

Interface strings live in `Resources/Localizable.xcstrings`; each key needs all four languages
(`python3 tools/validate_ios_assets.py` enforces it). Use `L10n` for strings built outside of `Text`.

## Build

```bash
xcodegen generate --spec iosApp/project.yml
xcodebuild -project iosApp/Catecismo.xcodeproj -scheme Catecismo -sdk iphonesimulator build
```

The Catechism text is reproduced from the Portuguese edition in the Diocese of Miracema PDF and originates in the
publication of the Libreria Editrice Vaticana. The app is not an official Vatican publication and does not replace
ecclesial or pastoral guidance.
