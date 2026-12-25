import 'dart:io';

import 'package:flutter/services.dart';
import 'package:permission_handler/permission_handler.dart';

class VoiceRecorderService {
  static const MethodChannel _channel =
      MethodChannel('com.mistiri.partner/voice_recorder');

  Future<void> start(String path) async {
    if (!Platform.isAndroid) {
      throw UnsupportedError(
          'Voice recording is currently available on Android.');
    }

    final permission = await Permission.microphone.request();
    if (!permission.isGranted) {
      throw StateError('Microphone permission is required to record audio.');
    }

    await _channel.invokeMethod<void>('start', {'path': path});
  }

  Future<String?> stop() => _channel.invokeMethod<String>('stop');

  Future<void> cancel() => _channel.invokeMethod<void>('cancel');
}
