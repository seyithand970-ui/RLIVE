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

## WebRTC mobile call screen (added)
The Discover screen now opens `lib/screens/call_page.dart`, which contains the first WebRTC call flow:
- Camera and microphone permission requests
- Local and remote video renderers
- Peer connection creation with a public STUN server
- Offer/answer exchange and ICE candidate relay through the signaling client
- Mute, camera toggle, next-match and hang-up controls

Set the signaling server address at build/run time (do not hardcode a production endpoint):
```bash
# Android emulator talking to a server running on the development computer
flutter run --dart-define=RLIVE_SIGNALING_URL=ws://10.0.2.2:8080

# Physical Android phone: use the computer's reachable LAN IP during local testing
flutter run --dart-define=RLIVE_SIGNALING_URL=ws://192.168.1.20:8080
```
Replace the example LAN address with the development computer's actual address. Production must use `wss://` behind TLS.

## Deploy the signaling server
A Render blueprint is included at the repository root (`render.yaml`). To deploy it:
1. Open Render and connect the GitHub repository `seyithand970-ui/RLIVE`.
2. Select the repository's `render.yaml` blueprint.
3. Create the web service and wait for deployment to finish.
4. Open the generated service URL with `/health`; it should return JSON with `ok: true`.
5. Use the service's secure WebSocket address (`wss://YOUR-SERVICE.onrender.com`) as `RLIVE_SIGNALING_URL` when building the mobile app.

The service is not deployed by committing this file. A Render account and an explicit deployment action are still required. Check the provider's current pricing before creating a paid service.

## Automated checks
GitHub Actions runs the Node signaling integration test and Flutter dependency/analyzer checks on pushes and pull requests. Check the Actions tab for the actual result.

## Important deployment and security limits
The signaling server is only a development foundation at this point. It is not deployed, has no account authentication or abuse throttling yet, and uses an in-memory queue that resets when restarted. The sample STUN server alone is not enough for reliable calls across all mobile networks; a production TURN service is required. Do not expose this prototype as a public service until authentication, TLS, rate limits, reporting/blocking, moderation and privacy controls are implemented.

## Next engineering milestones
1. Review GitHub Actions results and resolve any analyzer or test failures.
2. Deploy the signaling server behind TLS and configure a production `wss://` endpoint.
3. Add authenticated sessions, token validation, rate limits and abuse protection.
4. Deploy TURN and test calls across Wi-Fi and mobile data on two physical Android phones.
5. Add private rooms, invite links, room owner controls, block/report and moderation.
6. Add live streaming using an SFU.
7. Build and sign a release APK after physical-device testing.

## Safety and privacy requirements before public launch
- Restrict access to adults or implement a legally reviewed age-appropriate experience.
- Explicit camera/microphone consent and clear recording policy.
- Report, block, moderation and emergency disconnect.
- Rate limits, anti-spam, abuse detection and secure account deletion.
- Do not record or store calls by default.
