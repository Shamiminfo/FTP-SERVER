# Development Guide

## Workflow Commands

```bash
# Install dependencies
flutter pub get

# Generate localization classes from lib/l10n/*.arb
flutter gen-l10n

# Static analysis
flutter analyze

# Format check
dart format --output=none --set-exit-if-changed lib test

# Run tests
flutter test
```

---

## Localization

Localization is configured in `l10n.yaml`:
- Source ARB files: `lib/l10n/app_en.arb` (template) and `lib/l10n/app_bn.arb`
- Generated output: `lib/generated/l10n/app_localizations*.dart`

When adding new UI strings:
1. Add the key and English string to `lib/l10n/app_en.arb`.
2. Add the Bangla translation to `lib/l10n/app_bn.arb`.
3. Run `flutter gen-l10n`.

---

## Code Conventions

- **Formatting:** Follow `.editorconfig` (2 spaces for Dart/YAML/XML/ARB, 4 spaces for Java/Kotlin/Gradle).
- **Linting:** Configured in `analysis_options.yaml` using `package:flutter_lints/flutter.yaml`.
- **Tests:** Place unit and widget tests under `test/` with `*_test.dart` naming.
