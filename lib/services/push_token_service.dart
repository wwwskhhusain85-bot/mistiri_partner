import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';

class PushTokenService {
  StreamSubscription<User?>? _authSubscription;
  StreamSubscription<String>? _tokenSubscription;
  String? _uid;
  String? _token;

  Future<void> initialize() async {
    _authSubscription = FirebaseAuth.instance.authStateChanges().listen((user) {
      final previousUid = _uid;
      if (previousUid != null && previousUid != user?.uid) {
        unawaited(_deleteToken(previousUid));
      }
      _uid = user?.uid;
      unawaited(_saveToken());
    }, onError: (Object error) {
      debugPrint('Could not monitor auth for push registration: $error');
    });
    _tokenSubscription = FirebaseMessaging.instance.onTokenRefresh.listen(
      (token) {
        _token = token;
        unawaited(_saveToken());
      },
      onError: (Object error) =>
          debugPrint('Could not refresh push token: $error'),
    );
    _token = await FirebaseMessaging.instance.getToken();
    _uid = FirebaseAuth.instance.currentUser?.uid;
    await _saveToken();
  }

  Future<void> _saveToken() async {
    final uid = _uid;
    final token = _token;
    if (uid == null || token == null || token.isEmpty) return;
    final tokenId = token.replaceAll('/', '_');
    try {
      await FirebaseFirestore.instance
          .collection('users')
          .doc(uid)
          .collection('device_tokens')
          .doc(tokenId)
          .set({
        'token': token,
        'updatedAt': FieldValue.serverTimestamp(),
      });
    } catch (error) {
      debugPrint('Could not save push token: $error');
    }
  }

  Future<void> _deleteToken(String uid) async {
    final token = _token;
    if (token == null) return;
    final tokenId = token.replaceAll('/', '_');
    try {
      await FirebaseFirestore.instance
          .collection('users')
          .doc(uid)
          .collection('device_tokens')
          .doc(tokenId)
          .delete();
    } catch (error) {
      debugPrint('Could not remove signed-out push token: $error');
    }
  }

  Future<void> dispose() async {
    await _authSubscription?.cancel();
    await _tokenSubscription?.cancel();
  }
}
