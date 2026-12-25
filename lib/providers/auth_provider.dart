import 'dart:async';
import 'dart:io';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import '../services/cloudinary_service.dart';

class AuthProvider extends ChangeNotifier {
  bool _isLoggedIn = false;
  bool _isOnline = false;
  String? _phoneNumber;
  String? _email;
  String? _name;
  String? _profilePic;
  String? _userId;
  int? _age;
  String? _gender;
  String? _address;
  String? _workPhoto;
  int? _experienceYears;
  int? _experienceMonths;
  List<String> _categories = [];
  String? _role;
  String? _emergencyNumber;
  double _rating = 0.0;
  int _reviewCount = 0;
  DateTime? _sessionStartedAt;
  String? _approvalStatus;
  String? _errorMessage;
  Future<void> _initialization = Future<void>.value();
  StreamSubscription<User?>? _authSubscription;
  Map<String, dynamic>? _partnerProfile;

  bool get isLoggedIn => _isLoggedIn;
  bool get isOnline => _isOnline;
  bool get isApproved => _approvalStatus == 'approved';
  String? get phoneNumber => _phoneNumber;
  String? get email => _email;
  String? get name => _name;
  String? get profilePic => _profilePic;
  String? get userId => _userId;
  int? get age => _age;
  String? get gender => _gender;
  String? get address => _address;
  String? get workPhoto => _workPhoto;
  int? get experienceYears => _experienceYears;
  int? get experienceMonths => _experienceMonths;
  List<String> get categories => List.unmodifiable(_categories);
  String? get role => _role;
  String? get emergencyNumber => _emergencyNumber;
  double get rating => _rating;
  int get reviewCount => _reviewCount;
  DateTime? get sessionStartedAt => _sessionStartedAt;
  String? get errorMessage => _errorMessage;
  Future<void> get initialization => _initialization;

  AuthProvider() {
    if (Firebase.apps.isEmpty) return;
    final auth = FirebaseAuth.instance;
    _initialization = _loadUserData(auth.currentUser);
    _authSubscription = auth.authStateChanges().listen(
      (user) {
        _initialization = _loadUserData(user);
      },
      onError: (Object error) {
        _errorMessage = 'Authentication state could not be loaded: $error';
        notifyListeners();
      },
    );
  }

  Future<void> refreshUserData() async {
    if (Firebase.apps.isEmpty) return;
    await _loadUserData(FirebaseAuth.instance.currentUser);
  }

  Future<void> _loadUserData(User? user) async {
    if (user == null) {
      _clearSession();
      notifyListeners();
      return;
    }

    final profileSnapshot = await FirebaseFirestore.instance
        .collection('users')
        .doc(user.uid)
        .get();
    final partnerSnapshot = await FirebaseFirestore.instance
        .collection('partner_profiles')
        .doc(user.uid)
        .get();
    final profile = profileSnapshot.data() ?? <String, dynamic>{};
    _partnerProfile = partnerSnapshot.data();
    final partner = _partnerProfile ?? <String, dynamic>{};

    _isLoggedIn = true;
    _userId = user.uid;
    _phoneNumber = user.phoneNumber ?? profile['phone'] as String?;
    _email = user.email;
    _name = _stringValue(profile['name'] ?? partner['name']);
    _profilePic = _stringValue(profile['profilePic']);
    _age = _intValue(profile['age']);
    _gender = _stringValue(profile['gender']);
    _address = _stringValue(profile['address']);
    _workPhoto = _stringValue(profile['workPhoto']);
    _experienceYears = _intValue(profile['experienceYears']);
    _experienceMonths = _intValue(profile['experienceMonths']);
    _categories = List<String>.from(
      (partner['categories'] ?? profile['categories'] ?? const <String>[])
          as List,
    );
    _role = _stringValue(partner['role'] ?? profile['role']);
    _emergencyNumber = _stringValue(profile['emergencyNumber']);
    _isOnline = partner['isOnline'] == true;
    _approvalStatus = _stringValue(partner['approvalStatus']);
    _rating = _doubleValue(profile['rating']);
    _reviewCount = _intValue(profile['reviewCount']) ?? 0;
    _sessionStartedAt = user.metadata.lastSignInTime;
    _errorMessage = null;
    notifyListeners();
  }

  String nextOnboardingRoute({
    required String profileRoute,
    required String categoryRoute,
    required String homeRoute,
  }) {
    if ((_name ?? '').isEmpty) return profileRoute;
    if (_age == null || (_address ?? '').isEmpty) return profileRoute;
    if (_categories.isEmpty || (_role ?? '').isEmpty) return categoryRoute;
    return homeRoute;
  }

  Future<void> updateProfile({
    String? name,
    int? age,
    String? gender,
    String? address,
    String? workPhoto,
    int? experienceYears,
    int? experienceMonths,
    String? emergencyNumber,
    String? profilePic,
  }) async {
    final fields = <String, dynamic>{};
    if (name != null) fields['name'] = name;
    if (age != null) fields['age'] = age;
    if (gender != null) fields['gender'] = gender;
    if (address != null) fields['address'] = address;
    if (experienceYears != null) fields['experienceYears'] = experienceYears;
    if (experienceMonths != null) {
      fields['experienceMonths'] = experienceMonths;
    }
    if (emergencyNumber != null) fields['emergencyNumber'] = emergencyNumber;
    if (workPhoto != null) {
      fields['workPhoto'] = await _uploadIfLocal(workPhoto, 'work-photos');
    }
    if (profilePic != null) {
      fields['profilePic'] = await _uploadIfLocal(profilePic, 'profile-photos');
    }
    if (fields.isEmpty) return;
    await _saveUserFields(fields);
    if (name != null) _name = name;
    if (age != null) _age = age;
    if (gender != null) _gender = gender;
    if (address != null) _address = address;
    if (experienceYears != null) _experienceYears = experienceYears;
    if (experienceMonths != null) _experienceMonths = experienceMonths;
    if (emergencyNumber != null) _emergencyNumber = emergencyNumber;
    if (fields.containsKey('workPhoto')) _workPhoto = fields['workPhoto'];
    if (fields.containsKey('profilePic')) _profilePic = fields['profilePic'];
    notifyListeners();
  }

  Future<String> _uploadIfLocal(String value, String folder) async {
    if (value.startsWith('https://')) return value;
    return CloudinaryService().uploadImage(File(value), folder: folder);
  }

  Future<void> setCategories(List<String> categories, String role) async {
    final normalizedRole = role.trim().toLowerCase();
    final normalizedCategories = categories
        .map((category) => category.trim())
        .toSet()
        .toList();
    await _saveUserFields({
      'categories': normalizedCategories,
      'role': normalizedRole,
    });

    final userId = _requireUserId();
    final reference = FirebaseFirestore.instance
        .collection('partner_profiles')
        .doc(userId);
    final exists = await FirebaseFirestore.instance.runTransaction((
      transaction,
    ) async {
      final snapshot = await transaction.get(reference);
      if (snapshot.exists) {
        transaction.update(reference, {
          'categories': normalizedCategories,
          'role': normalizedRole,
          'updatedAt': FieldValue.serverTimestamp(),
        });
        return true;
      }
      transaction.set(reference, {
        'uid': userId,
        'name': _name ?? '',
        'phone': _phoneNumber ?? '',
        'role': normalizedRole,
        'categories': normalizedCategories,
        'isOnline': false,
        'approvalStatus': 'pending',
        'updatedAt': FieldValue.serverTimestamp(),
      });
      return false;
    });
    if (exists && _partnerProfile != null) {
      _partnerProfile!['categories'] = normalizedCategories;
      _partnerProfile!['role'] = normalizedRole;
    } else {
      await refreshUserData();
    }
    _categories = normalizedCategories;
    _role = normalizedRole;
    notifyListeners();
  }

  Future<void> toggleOnlineStatus() => setOnlineStatus(!_isOnline);

  Future<void> setOnlineStatus(bool status) async {
    final userId = _requireUserId();
    if (_partnerProfile == null) {
      throw StateError('Your partner profile is awaiting approval.');
    }
    await FirebaseFirestore.instance
        .collection('partner_profiles')
        .doc(userId)
        .update({
          'isOnline': status,
          'updatedAt': FieldValue.serverTimestamp(),
        });
    _isOnline = status;
    _partnerProfile!['isOnline'] = status;
    notifyListeners();
  }

  Future<void> logout() async {
    if (Firebase.apps.isNotEmpty) await FirebaseAuth.instance.signOut();
    _clearSession();
    notifyListeners();
  }

  Future<void> _saveUserFields(Map<String, dynamic> fields) async {
    await FirebaseFirestore.instance
        .collection('users')
        .doc(_requireUserId())
        .set({
          ...fields,
          'uid': _userId,
          'phone': _phoneNumber,
          'updatedAt': FieldValue.serverTimestamp(),
        }, SetOptions(merge: true));
  }

  String _requireUserId() {
    final uid = FirebaseAuth.instance.currentUser?.uid;
    if (uid == null) throw StateError('Sign in before saving your profile.');
    return uid;
  }

  void _clearSession() {
    _isLoggedIn = false;
    _isOnline = false;
    _phoneNumber = null;
    _email = null;
    _name = null;
    _profilePic = null;
    _userId = null;
    _age = null;
    _gender = null;
    _address = null;
    _workPhoto = null;
    _experienceYears = null;
    _experienceMonths = null;
    _categories = [];
    _role = null;
    _emergencyNumber = null;
    _rating = 0;
    _reviewCount = 0;
    _sessionStartedAt = null;
    _approvalStatus = null;
    _partnerProfile = null;
  }

  String? _stringValue(Object? value) => value is String ? value : null;

  int? _intValue(Object? value) => value is int ? value : null;

  double _doubleValue(Object? value) => value is num ? value.toDouble() : 0;

  @override
  void dispose() {
    unawaited(_authSubscription?.cancel());
    super.dispose();
  }
}
