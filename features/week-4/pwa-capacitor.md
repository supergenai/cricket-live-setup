# PWA and Capacitor Mobile Build

Convert web app to Progressive Web App and build native iOS/Android applications using Capacitor for app store distribution.

## Owner
Frontend Agent

## Priority
P0

## Acceptance Criteria
- [ ] PWA installable on desktop and mobile browsers
- [ ] Offline handling shows cached data gracefully
- [ ] iOS build compiles and runs on device
- [ ] Android build compiles and runs on device
- [ ] Live match functionality works in native apps
- [ ] App store metadata prepared (icons, screenshots, descriptions)
- [ ] Push notifications setup (FCM) - defer if time constrained

## Completed
- [x] (empty initially)

## Current Work
- [ ] PWA manifest and service worker
  - Create manifest.json with app metadata
  - Design app icons (multiple sizes)
  - Configure service worker for offline caching
  - Cache static assets (HTML, CSS, JS)
  - Define cache strategies (network-first vs cache-first)
  - Test PWA install flow on Chrome/Safari
  - Add "Add to Home Screen" prompt
- [ ] Offline handling (show cached data)
  - Cache recent match data
  - Display offline indicator in UI
  - Queue user actions when offline
  - Sync data when connection restored
  - Handle stale data gracefully
  - Test offline experience
- [ ] Capacitor iOS build
  - Install Capacitor and iOS dependencies
  - Initialize Capacitor project
  - Configure capacitor.config.ts
  - Build iOS app in Xcode
  - Test on iOS simulator
  - Test on physical iPhone device
  - Handle iOS-specific permissions (notifications)

## Next Steps
- [ ] Capacitor Android build
  - Configure Android platform
  - Build APK/AAB in Android Studio
  - Test on Android emulator
  - Test on physical Android device
  - Handle Android-specific permissions
  - Configure signing for release build
- [ ] App store metadata preparation
  - Create app icon assets (iOS and Android)
  - Design app screenshots (multiple device sizes)
  - Write app description (App Store and Play Store)
  - Prepare privacy policy URL
  - Define app category and keywords
  - Create promotional graphics
- [ ] Push notification setup (FCM) - defer if time constrained
  - Configure Firebase Cloud Messaging
  - Request notification permissions
  - Handle foreground/background notifications
  - Test notification delivery
  - Implement notification click handling
  - Create notification preferences UI
- [ ] App store submission preparation
  - Apple Developer account setup
  - Google Play Console setup
  - Create app listings
  - Complete store-specific requirements
