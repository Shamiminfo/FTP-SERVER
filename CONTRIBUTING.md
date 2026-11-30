# Contributing to FTP Server

Thank you for your interest in contributing to **FTP Server**!

---

## License & Contribution Terms

This project is licensed under the **Apache License 2.0** ([LICENSE](LICENSE)).

By submitting a Contribution (such as a Pull Request, patch, or issue snippet) to this repository, you agree that your Contribution is submitted under the terms and conditions of the **Apache License 2.0** (Section 5, *Submission of Contributions*), unless a separate written agreement applies.

---

## Getting Started

1. **Fork** the repository on GitHub.
2. **Clone** your fork locally:
   ```bash
   git clone https://github.com/<your-username>/ftp-server.git
   cd ftp-server
   ```
3. **Install dependencies and generate localizations:**
   ```bash
   flutter pub get
   flutter gen-l10n
   ```
4. **Run the application** on a connected Android device or emulator:
   ```bash
   flutter run
   ```
5. If testing HTTPS/FTPS locally, generate self-signed development certificates per [docs/CONFIGURATION.md](docs/CONFIGURATION.md). **Never commit private keys, keystores, or `.env` files.**

---

## Branch & Commit Conventions

1. Create a feature or fix branch from `main`:
   ```bash
   git checkout -b feat/your-feature-name
   ```
2. Follow [Conventional Commits](https://www.conventionalcommits.org/):
   - `feat: add passive port range configuration`
   - `fix: guard BuildContext after async gap`
   - `docs: update installation prerequisites`
   - `test: add unit tests for session timeout`

---

## Coding Conventions

- Follow `.editorconfig` (2 spaces for Dart/YAML/XML/ARB, 4 spaces for Java/Kotlin/Gradle).
- Format Dart code with `dart format .` before committing.
- Ensure `flutter analyze` and `flutter test` pass.
- Update `lib/l10n/app_en.arb` and `lib/l10n/app_bn.arb` and run `flutter gen-l10n` when adding user-facing strings.

---

## Submitting a Pull Request

1. Run local checks:
   ```bash
   dart format --output=none --set-exit-if-changed lib test
   flutter analyze
   flutter test
   ```
2. Push your branch to your fork and open a Pull Request against `main`.
3. Fill out `.github/PULL_REQUEST_TEMPLATE.md` completely.
