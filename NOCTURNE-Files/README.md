# NOCTURNE Files

A native SwiftUI file workspace for iPhone and iPad, built as an original NOCTURNE app.

## Features
- Browse files and folders inside the app's private Documents directory.
- Create, rename, delete and search text files.
- Import files through Apple's document picker.
- Export/share files using the iOS share sheet.
- Preview text files in the app.
- Dark NOCTURNE-inspired interface.

## Build
1. Open `NOCTURNE-Files.xcodeproj` in Xcode on a Mac.
2. Select the NOCTURNE Files target.
3. Set a unique Bundle Identifier and select your Apple development team under Signing & Capabilities.
4. Connect an iPhone or choose an iOS Simulator.
5. Press Run.

Requires a recent Xcode version and iOS 17 or later. Installation on a physical iPhone requires signing with an Apple development team. This project does not bypass iOS security or access files outside locations the user grants.

## Project structure
- `NOCTURNEFilesApp.swift` — app entry point
- `ContentView.swift` — native interface
- `FileWorkspace.swift` — sandbox-safe file operations
- `Info.plist` — app configuration
