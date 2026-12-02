import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_webrtc/flutter_webrtc.dart';
import 'package:permission_handler/permission_handler.dart';

import '../services/signaling_client.dart';

const String _signalingUrl = String.fromEnvironment('RLIVE_SIGNALING_URL');

class CallPage extends StatefulWidget {
  const CallPage({super.key});

  @override
  State<CallPage> createState() => _CallPageState();
}

class _CallPageState extends State<CallPage> {
  final RTCVideoRenderer _localRenderer = RTCVideoRenderer();
  final RTCVideoRenderer _remoteRenderer = RTCVideoRenderer();
  final List<RTCIceCandidate> _pendingIce = [];

  SignalingClient? _signaling;
  StreamSubscription<Map<String, dynamic>>? _eventSubscription;
  MediaStream? _localStream;
  RTCPeerConnection? _peerConnection;

  String _status = 'Bağlantı hazırlanıyor';
  String? _error;
  bool _busy = false;
  bool _connected = false;
  bool _queued = false;
  bool _muted = false;
  bool _cameraOff = false;
  bool _disposed = false;

  @override
  void initState() {
    super.initState();
    _initializeRenderers();
  }

  Future<void> _initializeRenderers() async {
    await _localRenderer.initialize();
    await _remoteRenderer.initialize();
    if (!mounted) return;
    setState(() => _status = 'Görüşmeye hazırsın');
  }

  Future<void> _startMatching() async {
    if (_busy || _disposed) return;
    if (_signalingUrl.isEmpty) {
      setState(() {
        _error = 'Sunucu adresi henüz tanımlanmadı. Sunucu dağıtıldıktan sonra RLIVE_SIGNALING_URL ayarlanacak.';
        _status = 'Sunucu yapılandırması bekleniyor';
      });
      return;
    }

    setState(() {
      _busy = true;
      _error = null;
      _status = 'Kamera ve mikrofon izni isteniyor';
    });

    try {
      final camera = await Permission.camera.request();
      final microphone = await Permission.microphone.request();
      if (!camera.isGranted || !microphone.isGranted) {
        throw StateError('Görüntülü sohbet için kamera ve mikrofon izinleri gerekli.');
      }

      _localStream ??= await navigator.mediaDevices.getUserMedia({
        'audio': true,
        'video': {
          'facingMode': 'user',
          'width': {'ideal': 640},
          'height': {'ideal': 480},
          'frameRate': {'ideal': 24},
        },
      });
      _localRenderer.srcObject = _localStream;

      final signaling = SignalingClient(Uri.parse(_signalingUrl));
      _signaling = signaling;
      _eventSubscription = signaling.events.listen(
        _handleSignalingEvent,
        onError: (Object error) {
          if (!mounted) return;
          setState(() {
            _error = 'Sunucu bağlantısı kesildi: $error';
            _status = 'Bağlantı hatası';
            _queued = false;
          });
        },
      );
      await signaling.connect();
      signaling.joinRandom();

      if (!mounted) return;
      setState(() {
        _queued = true;
        _status = 'Sana uygun biri aranıyor…';
      });
    } catch (error) {
      await _releaseMedia();
      if (!mounted) return;
      setState(() {
        _error = error.toString();
        _status = 'Bağlantı başlatılamadı';
      });
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _handleSignalingEvent(Map<String, dynamic> event) async {
    if (!mounted || _disposed) return;
    switch (event['type']) {
      case 'connected':
        setState(() => _status = 'Sunucuya bağlandı');
        break;
      case 'queued':
        setState(() {
          _queued = true;
          _status = 'Sana uygun biri aranıyor…';
        });
        break;
      case 'matched':
        setState(() {
          _queued = false;
          _status = 'Eşleşme bulundu, görüntü bağlantısı kuruluyor…';
        });
        await _onMatched(event['initiator'] == true);
        break;
      case 'signal':
        final payload = event['payload'];
        if (payload is Map) await _onSignal(Map<String, dynamic>.from(payload));
        break;
      case 'peer_left':
        await _closePeerConnection();
        if (mounted) {
          setState(() {
            _connected = false;
            _status = 'Diğer kullanıcı sohbetten ayrıldı';
          });
        }
        break;
      case 'error':
        if (mounted) {
          setState(() {
            _error = 'Sunucu hatası: ${event['code'] ?? 'unknown'}';
            _status = 'İşlem tamamlanamadı';
          });
        }
        break;
    }
  }

  Future<void> _onMatched(bool initiator) async {
    await _createPeerConnection();
    if (!initiator) return;

    final pc = _peerConnection;
    if (pc == null) return;
    final offer = await pc.createOffer({
      'offerToReceiveAudio': 1,
      'offerToReceiveVideo': 1,
    });
    await pc.setLocalDescription(offer);
    _signaling?.sendSignal(
      kind: 'offer',
      data: {'sdp': offer.sdp, 'type': offer.type},
    );
  }

  Future<void> _createPeerConnection() async {
    if (_peerConnection != null) return;
    final pc = await createPeerConnection({
      'sdpSemantics': 'unified-plan',
      'iceServers': [
        {'urls': 'stun:stun.l.google.com:19302'},
      ],
    });
    _peerConnection = pc;

    final stream = _localStream;
    if (stream != null) {
      for (final track in stream.getTracks()) {
        await pc.addTrack(track, stream);
      }
    }

    pc.onIceCandidate = (candidate) {
      if (candidate.candidate == null) return;
      _signaling?.sendSignal(
        kind: 'ice',
        data: {
          'candidate': candidate.candidate,
          'sdpMid': candidate.sdpMid,
          'sdpMLineIndex': candidate.sdpMLineIndex,
        },
      );
    };

    pc.onTrack = (event) {
      if (event.streams.isNotEmpty) {
        _remoteRenderer.srcObject = event.streams.first;
      }
      if (mounted) {
        setState(() {
          _connected = true;
          _status = 'Görüntülü sohbet başladı';
          _error = null;
        });
      }
    };

    pc.onConnectionState = (state) {
      if (!mounted) return;
      if (state == RTCPeerConnectionState.RTCPeerConnectionStateConnected) {
        setState(() {
          _connected = true;
          _status = 'Görüntülü sohbet başladı';
        });
      } else if (state == RTCPeerConnectionState.RTCPeerConnectionStateFailed) {
        setState(() {
          _connected = false;
          _status = 'Bağlantı kurulamadı; TURN sunucusu gerekebilir';
        });
      } else if (state == RTCPeerConnectionState.RTCPeerConnectionStateDisconnected) {
        setState(() {
          _connected = false;
          _status = 'Bağlantı kesildi, yeniden deneniyor…';
        });
      }
    };
  }

  Future<void> _onSignal(Map<String, dynamic> payload) async {
    final kind = payload['kind'];
    final data = payload['data'];
    if (data is! Map) return;
    final values = Map<String, dynamic>.from(data);

    if (kind == 'offer') {
      await _createPeerConnection();
      final pc = _peerConnection;
      if (pc == null) return;
      await pc.setRemoteDescription(
        RTCSessionDescription(values['sdp'] as String?, values['type'] as String?),
      );
      await _flushPendingIce();
      final answer = await pc.createAnswer({
        'offerToReceiveAudio': 1,
        'offerToReceiveVideo': 1,
      });
      await pc.setLocalDescription(answer);
      _signaling?.sendSignal(
        kind: 'answer',
        data: {'sdp': answer.sdp, 'type': answer.type},
      );
    } else if (kind == 'answer') {
      final pc = _peerConnection;
      if (pc == null) return;
      await pc.setRemoteDescription(
        RTCSessionDescription(values['sdp'] as String?, values['type'] as String?),
      );
      await _flushPendingIce();
    } else if (kind == 'ice') {
      final candidate = RTCIceCandidate(
        values['candidate'] as String?,
        values['sdpMid'] as String?,
        values['sdpMLineIndex'] as int?,
      );
      final pc = _peerConnection;
      if (pc == null || await pc.getRemoteDescription() == null) {
        _pendingIce.add(candidate);
      } else {
        await pc.addCandidate(candidate);
      }
    }
  }

  Future<void> _flushPendingIce() async {
    final pc = _peerConnection;
    if (pc == null) return;
    for (final candidate in List<RTCIceCandidate>.from(_pendingIce)) {
      await pc.addCandidate(candidate);
    }
    _pendingIce.clear();
  }

  Future<void> _nextPerson() async {
    _signaling?.leaveCall();
    await _closePeerConnection();
    if (!mounted) return;
    setState(() {
      _connected = false;
      _queued = false;
      _status = 'Yeni eşleşme aranıyor…';
    });
    _signaling?.joinRandom();
  }

  Future<void> _toggleMicrophone() async {
    final stream = _localStream;
    if (stream == null) return;
    final next = !_muted;
    for (final track in stream.getAudioTracks()) {
      track.enabled = !next;
    }
    setState(() => _muted = next);
  }

  Future<void> _toggleCamera() async {
    final stream = _localStream;
    if (stream == null) return;
    final next = !_cameraOff;
    for (final track in stream.getVideoTracks()) {
      track.enabled = !next;
    }
    setState(() => _cameraOff = next);
  }

  Future<void> _closePeerConnection() async {
    final pc = _peerConnection;
    _peerConnection = null;
    _pendingIce.clear();
    _remoteRenderer.srcObject = null;
    _connected = false;
    await pc?.close();
    await pc?.dispose();
  }

  Future<void> _releaseMedia() async {
    final stream = _localStream;
    _localStream = null;
    _localRenderer.srcObject = null;
    if (stream != null) {
      for (final track in stream.getTracks()) {
        await track.stop();
      }
      await stream.dispose();
    }
  }

  Future<void> _endSession() async {
    _signaling?.leaveCall();
    _signaling?.leaveQueue();
    await _closePeerConnection();
    await _eventSubscription?.cancel();
    _eventSubscription = null;
    await _signaling?.dispose();
    _signaling = null;
    await _releaseMedia();
    if (mounted) Navigator.of(context).pop();
  }

  @override
  void dispose() {
    _disposed = true;
    _eventSubscription?.cancel();
    _signaling?.dispose();
    _peerConnection?.close();
    _localRenderer.srcObject = null;
    _remoteRenderer.srcObject = null;
    _localRenderer.dispose();
    _remoteRenderer.dispose();
    final stream = _localStream;
    if (stream != null) {
      for (final track in stream.getTracks()) {
        track.stop();
      }
      stream.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF080D18),
      appBar: AppBar(
        title: const Text('RLIVE • Görüntülü sohbet'),
        backgroundColor: const Color(0xFF080D18),
        actions: [
          IconButton(
            tooltip: 'Sohbeti bitir',
            onPressed: _endSession,
            icon: const Icon(Icons.close),
          ),
        ],
      ),
      body: SafeArea(
        child: Column(
          children: [
            Expanded(
              child: Container(
                width: double.infinity,
                margin: const EdgeInsets.fromLTRB(14, 8, 14, 10),
                clipBehavior: Clip.antiAlias,
                decoration: BoxDecoration(
                  color: const Color(0xFF151E31),
                  borderRadius: BorderRadius.circular(24),
                ),
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    if (_remoteRenderer.srcObject != null)
                      RTCVideoView(_remoteRenderer, objectFit: RTCVideoViewObjectFit.RTCVideoViewObjectFitCover)
                    else
                      _placeholder(),
                    if (_localRenderer.srcObject != null)
                      Positioned(
                        right: 12,
                        top: 12,
                        width: 112,
                        height: 154,
                        child: ClipRRect(
                          borderRadius: BorderRadius.circular(16),
                          child: RTCVideoView(
                            _localRenderer,
                            mirror: true,
                            objectFit: RTCVideoViewObjectFit.RTCVideoViewObjectFitCover,
                          ),
                        ),
                      ),
                    Positioned(
                      left: 14,
                      right: 14,
                      bottom: 14,
                      child: DecoratedBox(
                        decoration: BoxDecoration(
                          color: Colors.black.withValues(alpha: .48),
                          borderRadius: BorderRadius.circular(14),
                        ),
                        child: Padding(
                          padding: const EdgeInsets.all(12),
                          child: Text(_status, textAlign: TextAlign.center, style: const TextStyle(fontWeight: FontWeight.w600)),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            if (_error != null)
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 4),
                child: Text(_error!, style: const TextStyle(color: Color(0xFFFF9EAA), fontSize: 12), textAlign: TextAlign.center),
              ),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 18),
              child: Column(
                children: [
                  if (!_queued && !_connected)
                    SizedBox(
                      width: double.infinity,
                      child: FilledButton.icon(
                        onPressed: _busy ? null : _startMatching,
                        icon: const Icon(Icons.search),
                        label: Text(_busy ? 'Bağlanıyor…' : 'Rastgele eşleşme başlat'),
                        style: FilledButton.styleFrom(backgroundColor: const Color(0xFF9275FF), padding: const EdgeInsets.symmetric(vertical: 15)),
                      ),
                    ),
                  if (_queued || _connected)
                    Row(
                      children: [
                        Expanded(child: _ControlButton(icon: _muted ? Icons.mic_off : Icons.mic, label: _muted ? 'Mikrofon kapalı' : 'Mikrofon', onTap: _toggleMicrophone)),
                        const SizedBox(width: 8),
                        Expanded(child: _ControlButton(icon: _cameraOff ? Icons.videocam_off : Icons.videocam, label: _cameraOff ? 'Kamera kapalı' : 'Kamera', onTap: _toggleCamera)),
                        const SizedBox(width: 8),
                        Expanded(child: _ControlButton(icon: Icons.skip_next, label: 'Sonraki', onTap: _nextPerson)),
                      ],
                    ),
                  const SizedBox(height: 8),
                  Text(
                    'Güvenliğin için istemediğin bir görüşmeyi hemen bitirebilirsin.',
                    style: TextStyle(color: Colors.white.withValues(alpha: .55), fontSize: 11),
                    textAlign: TextAlign.center,
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _placeholder() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(28),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.video_call_outlined, size: 62, color: Color(0xFFC4B7FF)),
            const SizedBox(height: 14),
            const Text('Yeni bir bağlantıya hazır mısın?', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold), textAlign: TextAlign.center),
            const SizedBox(height: 8),
            Text(
              _queued ? 'Sıradasın. Bir kullanıcı bağlandığında görüntü otomatik açılacak.' : 'Başlamak için rastgele eşleşme düğmesine dokun.',
              style: const TextStyle(color: Color(0xFFAAB5C8), height: 1.5),
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }
}

class _ControlButton extends StatelessWidget {
  const _ControlButton({required this.icon, required this.label, required this.onTap});

  final IconData icon;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return OutlinedButton(
      onPressed: onTap,
      style: OutlinedButton.styleFrom(
        padding: const EdgeInsets.symmetric(vertical: 13, horizontal: 4),
        foregroundColor: Colors.white,
        side: BorderSide(color: Colors.white.withValues(alpha: .18)),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 20),
          const SizedBox(height: 4),
          Text(label, style: const TextStyle(fontSize: 10)),
        ],
      ),
    );
  }
}
