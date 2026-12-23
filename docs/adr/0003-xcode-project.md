# 0003. Hand-written Xcode project with synchronized folders

Status: proposed, 23 December 2026

## Context

No project generator is installed, and unnecessary dependencies are ruled out. Hand-maintained project files usually suffer from per-file entries and merge conflicts.

## Decision

Commit one `project.pbxproj` using object version 77 and file-system-synchronized groups, with all settings in xcconfig files, a shared scheme and a test plan. The architecture appendix has the full text.

## Alternatives

- **XcodeGen or Tuist:** solves the same problem with an extra tool everyone must install.
- **App as a Swift package:** cannot by itself produce a normal signed iOS app.
- **Classic groups:** every new file edits the project.

## Consequences

Requires Xcode 16 or later. Files join a target by location, so no stray files may sit in target folders. The text has been syntax-checked but not built; task 2.1 proves it, with creation in Xcode as the fallback.
