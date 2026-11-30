# Security Policy

## Supported Versions

This project is currently in pre-release (`1.0.0+1`). Security updates will apply to the latest `main` branch once published.

| Version | Supported |
| :--- | :--- |
| `1.0.x` (pre-release) | Pending initial release |

---

## Reporting a Vulnerability

If you discover a security vulnerability in **Local FTP Server**, please **do not** open a public GitHub issue.

Instead, report it privately to the repository maintainer via GitHub Security Advisories (**Security -> Advisories -> Report a vulnerability**) once the repository is hosted on GitHub.

When reporting, please include:
- A clear description of the vulnerability and affected component (e.g., FTP server, HTTP web server, authentication, or SQLite storage).
- Steps to reproduce or a minimal proof-of-concept.
- Potential impact on local network users or device storage.

---

## Security Design & Operational Notes

- **Local Network Scope:** This application is designed for **trusted local Wi-Fi networks**, not public internet exposure.
- **Plaintext Protocols:** Plain FTP (`port 2121`) and HTTP (`port 8080`) transmit credentials and file data unencrypted. Prefer **FTPS** or **HTTPS** when operating on shared networks.
- **Default Credentials:** Change any default usernames or passwords before enabling the server.
- **TLS Certificates:** Development/local TLS private keys must never be committed to version control.
