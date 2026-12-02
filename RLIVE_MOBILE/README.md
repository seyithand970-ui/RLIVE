# RLIVE Mobile — Flutter starter

RLIVE is planned as a mobile-only social video chat app. Android is the first target; iOS can follow from the same Flutter codebase.

## Included in this source package
- Flutter mobile app shell and dark visual identity
- Bottom navigation: Discover, Rooms, Live, Profile
- Random-match and call-preview screens
- Feature placeholders for private rooms and live streaming
- Android internet, camera and microphone manifest permissions
- `flutter_webrtc` and `permission_handler` dependencies prepared for the next integration stage

## Important status
This is an early mobile UI/source foundation, **not yet a functioning video-chat service**. No account backend, matchmaker, signaling server, TURN server, SFU, room persistence, or live streaming is connected. The call preview deliberately tells the user that real calls are not yet active.

## Generate native platform scaffolding
Install Flutter SDK, then in this project directory run:
```bash
flutter create --platforms=android,ios .
flutter pub get
flutter run
```
The generated Android project may replace the Android manifest; re-apply the permissions in `android/app/src/main/AndroidManifest.xml` if needed. For iOS, add camera/microphone usage strings shown in `ios/Runner/Info.plist.additions`.

## Next engineering milestones
1. Generate native Android project and run static analysis.
2. Add authentication, age-appropriate onboarding and user profiles.
3. Implement authenticated WebSocket signaling and random matching.
4. Implement 1:1 WebRTC with TURN fallback and connection lifecycle.
5. Add private rooms, invite links, room owner controls, block/report and moderation.
6. Add live streaming using an SFU.
7. Test on physical Android devices and build a signed release APK.

## Safety and privacy requirements before public launch
- Restrict access to adults or implement a legally reviewed age-appropriate experience.
- Explicit camera/microphone consent and clear recording policy.
- Report, block, moderation and emergency disconnect.
- Rate limits, anti-spam, abuse detection and secure account deletion.
- Do not record or store calls by default.
