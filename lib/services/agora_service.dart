import 'package:agora_rtc_engine/agora_rtc_engine.dart';
import 'package:cloud_functions/cloud_functions.dart';
import 'package:permission_handler/permission_handler.dart';

import '../config/integration_config.dart';

class AgoraService {
  RtcEngine? _engine;

  RtcEngine get engine {
    final engine = _engine;
    if (engine == null) {
      throw Exception('Agora engine is not initialized.');
    }
    return engine;
  }

  Future<void> initialize() async {
    if (_engine != null) return;
    if (!IntegrationConfig.isAgoraConfigured) {
      throw Exception('Agora App ID is not configured.');
    }

    final microphonePermission = await Permission.microphone.request();
    if (!microphonePermission.isGranted) {
      throw StateError('Microphone permission is required to make a call.');
    }

    final engine = createAgoraRtcEngine();
    try {
      await engine.initialize(
        RtcEngineContext(appId: IntegrationConfig.agoraAppId),
      );
      await engine.enableAudio();
      await engine.disableVideo();
      _engine = engine;
    } catch (_) {
      await engine.release();
      rethrow;
    }
  }

  Future<void> joinChannel({
    required String channelName,
  }) async {
    final response = await FirebaseFunctions.instanceFor(
      region: 'us-central1',
    ).httpsCallable('generateAgoraToken').call({
      'channelName': channelName,
    });
    final data = Map<String, dynamic>.from(response.data as Map);
    final token = data['token'] as String?;
    final uid = data['uid'];
    if (token == null || token.isEmpty || uid is! int || uid <= 0) {
      throw StateError('The call service returned invalid credentials.');
    }

    await engine.joinChannel(
      token: token,
      channelId: channelName,
      uid: uid,
      options: const ChannelMediaOptions(
        channelProfile: ChannelProfileType.channelProfileCommunication,
        publishCameraTrack: false,
        publishMicrophoneTrack: true,
        autoSubscribeAudio: true,
        autoSubscribeVideo: false,
      ),
    );
  }

  Future<void> leaveChannel() => engine.leaveChannel();

  Future<void> dispose() async {
    await _engine?.release();
    _engine = null;
  }
}
