# Release & GitHub Administration Guide

**Repository:** `ftp-server`  
**Author & Copyright:** Md. Shamim Hossen (`Copyright 2026 Md. Shamim Hossen`)  
**License:** Apache-2.0  

---

## 1. Initial Publication Policy

- The initial GitHub publication (`ftp-server`, Public) is **Source Code Only**.
- Do **not** attach or upload APK binaries in the initial release.
- APK distribution will be handled in a later verified release after configuring a unique `applicationId` and release signing keystore.

---

## 2. Semantic Versioning

This project follows [Semantic Versioning](https://semver.org/):
- `MAJOR.MINOR.PATCH` (e.g., `1.0.0` initial stable source release).
- Keep [CHANGELOG.md](../CHANGELOG.md) updated for every release.

---

## 3. Recommended GitHub Labels

Configure the following labels in **Issues -> Labels**:
- `bug` — Something isn't working
- `enhancement` — New feature or request
- `documentation` — Improvements or additions to documentation
- `security` — Security vulnerability or hardening
- `good first issue` — Good for newcomers
- `help wanted` — Extra attention is needed
- `question` — Further information is requested
- `duplicate` — This issue or pull request already exists
- `wontfix` — This will not be worked on

Enable **GitHub Discussions** if you want a dedicated Q&A and ideas forum separate from bug/feature issues.

---

## 4. Recommended GitHub Security & Branch Protection Settings

After pushing to GitHub, enable the following in **Repository Settings -> Code security and analysis** and **Branches**:
1. **Secret Scanning** & **Push Protection** — prevents accidental commits of keys/tokens.
2. **Dependabot Alerts** & **Dependabot Security Updates** — complements `.github/dependabot.yml`.
3. **Code Scanning (CodeQL)** — optional automated security scanning for Java/actions.
4. **Branch Protection (`main`)** — require pull requests and passing `Analyze & Test` CI checks before merging.

*(Note: These settings must be enabled and verified in the GitHub repository UI; they are not active until configured on GitHub.)*
