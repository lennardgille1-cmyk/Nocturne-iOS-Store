# NOCTURNE — iOS Store

A mobile-first progressive web app for discovering iOS apps, signing tools and developer projects.

## Features
- Responsive dark-first interface and optional light theme
- Search, category filters, sorting and saved favorites
- App profiles with platform, installation notes and official links
- Download actions open developer-controlled pages or official App Store listings
- PWA manifest and offline shell caching
- No external JavaScript dependencies

## Downloads and installation
NOCTURNE does not mirror IPA files or re-sign apps. A static GitHub Pages site cannot securely sign iOS apps or install them onto a device. Download links point to project-controlled websites or official App Store listings. Signing and installation happen using the developer's documented workflow and Apple's supported mechanisms.

## Deploy
Enable GitHub Pages for the main branch and repository root. Open the published HTTPS site in Safari and use Share → Add to Home Screen.

## Add an app
Edit the APPS array in app.js. Add only download destinations checked and controlled by the developer or an official app store.

## Security
NOCTURNE is independent and not affiliated with Apple. It does not bypass Apple security, host third-party IPA files, validate certificates, or guarantee external downloads. Never install unknown profiles or certificates.