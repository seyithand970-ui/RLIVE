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

## Signaling server foundation (added)
A first Node.js WebSocket signaling server is in `../RLIVE_SERVER`. It currently supports:
- `/health` health check
- `join_random` / `leave_queue` random queue operations
- `matched` events with a single designated offer initiator
- `signal` relay for WebRTC offer, answer and ICE messages
- `leave_call` and `peer_left` cleanup events

Run it locally with Node.js 20+:
```bash
cd RLIVE_SERVER
npm install
npm start
```
The Flutter-side protocol wrapper is `lib/services/signaling_client.dart`. Supply a deployed secure `wss://` URL from app configuration before connecting a real device.

## Next engineering milestones
1. Generate native Android project and run Flutter static analysis.
2. Add authenticated WebSocket signaling, token validation and abuse/rate controls.
3. Connect Flutter WebRTC peer connections, local camera/microphone tracks and ICE exchange.
4. Deploy a TURN service and test networks with restrictive NAT/firewalls.
5. Add private rooms, invite links, room owner controls, block/report and moderation.
6. Add live streaming using an SFU.
7. Test on physical Android devices and build a signed release APK.

## Safety and privacy requirements before public launch
- Restrict access to adults or implement a legally reviewed age-appropriate experience.
- Explicit camera/microphone consent and clear recording policy.
- Report, block, moderation and emergency disconnect.
- Rate limits, anti-spam, abuse detection and secure account deletion.
- Do not record or store calls by default.
