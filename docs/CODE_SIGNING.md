# Code signing policy

KEYTECH releases are signed through the [SignPath Foundation](https://signpath.org/)
open-source program. The certificate is issued to SignPath Foundation, which acts as
the publisher and vouches that the binaries were built from this repository.

## What gets signed

Only the two binaries produced by this repository's GitHub Actions workflow
(`.github/workflows/release.yml`, triggered by a `v*` tag):

- `keytech.exe` — the application, built from `src/` and `third_party/ViGEmClient`
- `keytech-setup.msi` — the Windows Installer package, built from `installer/keytech.wxs`
  with the WiX Toolset, wrapping the signed `keytech.exe`

The portable ZIP is not signed as an archive; the `keytech.exe` inside it is the
same signed binary.

## How signing happens

- Builds run only in GitHub Actions on `windows-latest` with the repository's own
  workflow; no binary is signed from a developer machine or from a fork.
- `keytech.exe` is signed first, then the MSI is built around the signed engine,
  then the MSI is signed.
- Signing requests use project `keytech`, signing policy `release-signing`, and the
  artifact configurations `windows-exe` (for `keytech.exe`) and `windows-msi` (for
  `keytech-setup.msi`).
- Nobody holds the private key; it lives in SignPath's HSM.

## Roles

| Role | Person | Responsibility |
|---|---|---|
| Author / maintainer | [@MangoOnTop](https://github.com/MangoOnTop) | Writes code, tags releases |
| Reviewer / approver | [@MangoOnTop](https://github.com/MangoOnTop) | Reviews changes and approves signing requests |

Single-maintainer project: the maintainer is the only approver, and every signing
request is traceable to a tag in this public repository.

## Reporting a problem

If a signed KEYTECH binary behaves unexpectedly, open an issue at
<https://github.com/MangoOnTop/keytech/issues>. SignPath Foundation can be asked to
revoke the certificate through their published contact address; see
<https://signpath.org/terms>.
