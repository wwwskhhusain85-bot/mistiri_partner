import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';

import '../utils/job_categories.dart';

enum JobStatus { incoming, accepted, running, done, cancelled }

class Job {
  final String id;
  final String customerName;
  final String customerPhone;
  final String location;
  final String address;
  final DateTime dateTime;
  final String issue;
  final String category;
  final JobStatus status;
  final double? amount;
  final String? notes;
  final String? photoUrl;
  final String serviceArea;
  final DateTime? proposedDateTime;
  final double? latitude;
  final double? longitude;

  const Job({
    required this.id,
    required this.customerName,
    required this.customerPhone,
    required this.location,
    required this.address,
    required this.dateTime,
    required this.issue,
    required this.category,
    required this.status,
    this.amount,
    this.notes,
    this.photoUrl,
    this.serviceArea = '',
    this.proposedDateTime,
    this.latitude,
    this.longitude,
  });

  factory Job.fromDocument(
    QueryDocumentSnapshot<Map<String, dynamic>> document,
  ) {
    final data = document.data();
    final rawStatus = data['status'] as String? ?? '';
    final dateValue = data['dateTime'];
    final proposal = data['rescheduleProposal'];
    final proposedDate =
        proposal is Map<String, dynamic> ? proposal['dateTime'] : null;
    return Job(
      id: document.id,
      customerName: data['customerName'] as String? ?? 'Customer',
      customerPhone: '',
      location: data['serviceArea'] as String? ?? '',
      address: '',
      dateTime: dateValue is Timestamp
          ? dateValue.toDate()
          : DateTime.fromMillisecondsSinceEpoch(0),
      issue: data['issue'] as String? ?? '',
      category: data['category'] as String? ?? '',
      status: switch (rawStatus) {
        'accepted' => JobStatus.accepted,
        'running' => JobStatus.running,
        'completed' => JobStatus.done,
        'cancelled' => JobStatus.cancelled,
        _ => JobStatus.incoming,
      },
      amount: (data['amount'] as num?)?.toDouble(),
      notes: data['notes'] as String?,
      photoUrl: data['photo'] as String?,
      serviceArea: data['serviceArea'] as String? ?? '',
      proposedDateTime:
          proposedDate is Timestamp ? proposedDate.toDate() : null,
    );
  }

  Job withPrivateDetails(Map<String, dynamic>? details) {
    if (details == null) return this;
    return Job(
      id: id,
      customerName: details['customerName'] as String? ?? customerName,
      customerPhone: details['customerPhone'] as String? ?? '',
      location: location,
      address: details['address'] as String? ?? '',
      dateTime: dateTime,
      issue: issue,
      category: category,
      status: status,
      amount: amount,
      notes: notes,
      photoUrl: photoUrl,
      serviceArea: serviceArea,
      proposedDateTime: proposedDateTime,
      latitude: (details['latitude'] as num?)?.toDouble(),
      longitude: (details['longitude'] as num?)?.toDouble(),
    );
  }
}

class JobProvider extends ChangeNotifier {
  final Map<String, Job> _assignedJobs = {};
  final Map<String, Job> _incomingJobs = {};
  final Map<String, Map<String, dynamic>> _privateDetails = {};
  final Map<String, StreamSubscription<DocumentSnapshot<Map<String, dynamic>>>>
      _detailsSubscriptions = {};
  String? _errorMessage;
  String? _uid;
  Map<String, dynamic>? _partnerProfile;
  StreamSubscription<User?>? _authSubscription;
  StreamSubscription<DocumentSnapshot<Map<String, dynamic>>>?
      _partnerSubscription;
  StreamSubscription<QuerySnapshot<Map<String, dynamic>>>?
      _assignedSubscription;
  StreamSubscription<QuerySnapshot<Map<String, dynamic>>>?
      _incomingSubscription;

  JobProvider() {
    if (Firebase.apps.isEmpty) return;
    _authSubscription = FirebaseAuth.instance.authStateChanges().listen(
          _watchPartnerProfile,
          onError: (Object error) =>
              _setError('Could not monitor sign-in: $error'),
        );
  }

  List<Job> get jobs => _allJobs;
  Job? get currentRunningJob {
    for (final job in _allJobs) {
      if (job.status == JobStatus.running) return job;
    }
    return null;
  }

  String? get errorMessage => _errorMessage;
  List<Job> get incomingJobs =>
      _allJobs.where((job) => job.status == JobStatus.incoming).toList();
  List<Job> get acceptedJobs =>
      _allJobs.where((job) => job.status == JobStatus.accepted).toList();
  List<Job> get runningJobs =>
      _allJobs.where((job) => job.status == JobStatus.running).toList();
  List<Job> get doneJobs =>
      _allJobs.where((job) => job.status == JobStatus.done).toList();
  List<Job> get cancelledJobs =>
      _allJobs.where((job) => job.status == JobStatus.cancelled).toList();

  List<Job> get _allJobs {
    final combined = {..._assignedJobs, ..._incomingJobs}
        .values
        .map((job) => job.withPrivateDetails(_privateDetails[job.id]))
        .toList();
    combined.sort((a, b) => b.dateTime.compareTo(a.dateTime));
    return combined;
  }

  void _watchPartnerProfile(User? user) {
    unawaited(_partnerSubscription?.cancel());
    unawaited(_assignedSubscription?.cancel());
    unawaited(_incomingSubscription?.cancel());
    _assignedJobs.clear();
    _incomingJobs.clear();
    _clearPrivateDetails();
    _partnerProfile = null;
    _uid = user?.uid;
    if (user == null) {
      notifyListeners();
      return;
    }

    _partnerSubscription = FirebaseFirestore.instance
        .collection('partner_profiles')
        .doc(user.uid)
        .snapshots()
        .listen(
      (snapshot) {
        _partnerProfile = snapshot.data();
        _watchRequests();
        notifyListeners();
      },
      onError: (Object error) =>
          _setError('Could not load partner approval: $error'),
    );
  }

  void _watchRequests() {
    unawaited(_assignedSubscription?.cancel());
    unawaited(_incomingSubscription?.cancel());
    _assignedJobs.clear();
    _incomingJobs.clear();
    _clearPrivateDetails();
    final userId = _uid;
    final profile = _partnerProfile;
    if (userId == null ||
        profile == null ||
        profile['approvalStatus'] != 'approved') {
      notifyListeners();
      return;
    }

    _assignedSubscription = FirebaseFirestore.instance
        .collection('service_requests')
        .where('partnerUid', isEqualTo: userId)
        .snapshots()
        .listen(
      (snapshot) {
        _assignedJobs
          ..clear()
          ..addEntries(snapshot.docs.map(
            (document) => MapEntry(document.id, Job.fromDocument(document)),
          ));
        _watchPrivateDetails();
        notifyListeners();
      },
      onError: (Object error) =>
          _setError('Could not load your service requests: $error'),
    );

    if (profile['isOnline'] == true) {
      _incomingSubscription = FirebaseFirestore.instance
          .collection('service_requests')
          .where('status', isEqualTo: 'searching')
          .snapshots()
          .listen(
        (snapshot) {
          final role = profile['role'] as String? ?? '';
          final categories = (profile['categories'] as List? ?? const [])
              .whereType<String>()
              .toList();
          final matching = snapshot.docs.where((document) {
            final data = document.data();
            final requestCategory = data['category'] as String? ?? '';
            final acceptedCategories =
                normalizePartnerCategories(categories).toSet();
            final categoryMatch = normalizePartnerCategories(
              [requestCategory],
            ).any(acceptedCategories.contains);
            return data['role'] == role && categoryMatch;
          });
          _incomingJobs
            ..clear()
            ..addEntries(matching.map(
              (document) => MapEntry(document.id, Job.fromDocument(document)),
            ));
          notifyListeners();
        },
        onError: (Object error) =>
            _setError('Could not load matching requests: $error'),
      );
    }
  }

  void _clearPrivateDetails() {
    for (final subscription in _detailsSubscriptions.values) {
      unawaited(subscription.cancel());
    }
    _detailsSubscriptions.clear();
    _privateDetails.clear();
  }

  void _watchPrivateDetails() {
    final permitted = _assignedJobs.values
        .where((job) => [JobStatus.accepted, JobStatus.running, JobStatus.done]
            .contains(job.status))
        .map((job) => job.id)
        .toSet();
    for (final id in _detailsSubscriptions.keys.toList()) {
      if (!permitted.contains(id)) {
        unawaited(_detailsSubscriptions.remove(id)!.cancel());
        _privateDetails.remove(id);
      }
      for (final id in permitted) {
        if (_detailsSubscriptions.containsKey(id)) continue;
        _detailsSubscriptions[id] = FirebaseFirestore.instance
            .collection('service_requests')
            .doc(id)
            .collection('partner_details')
            .doc('private')
            .snapshots()
            .listen((snapshot) {
          final data = snapshot.data();
          if (data == null) {
            _privateDetails.remove(id);
          } else {
            _privateDetails[id] = data;
          }
          notifyListeners();
        }, onError: (Object error) {
          _setError('Could not load customer details: $error');
        });
      }
    }
  }

  Future<bool> acceptJob(String jobId) async {
    final userId = _uid;
    final profile = _partnerProfile;
    if (userId == null || profile == null) return _deny('Sign in is required.');
    return _updateRequest(jobId, {
      'status': 'accepted',
      'partnerUid': userId,
      'providerName': profile['name'] ?? '',
      'providerRole': profile['role'] ?? '',
      'acceptedAt': FieldValue.serverTimestamp(),
      'updatedAt': FieldValue.serverTimestamp(),
    });
  }

  Future<bool> startJob(String jobId) => _updateRequest(jobId, {
        'status': 'running',
        'startedAt': FieldValue.serverTimestamp(),
        'updatedAt': FieldValue.serverTimestamp(),
      });

  Future<bool> completeJob(String jobId, {double? amount}) =>
      _updateRequest(jobId, {
        'status': 'completed',
        if (amount != null) 'amount': amount,
        'completedAt': FieldValue.serverTimestamp(),
        'updatedAt': FieldValue.serverTimestamp(),
      });

  Future<bool> cancelJob(String jobId) {
    final job = getJobById(jobId);
    if (job?.status != JobStatus.accepted) {
      return Future.value(
        _deny('Only accepted jobs can be cancelled by the partner.'),
      );
    }
    return _updateRequest(jobId, {
      'status': 'cancelled',
      'updatedAt': FieldValue.serverTimestamp(),
    });
  }

  Future<bool> proposeReschedule(
    String jobId,
    DateTime proposedDateTime,
  ) async {
    final userId = _uid;
    if (userId == null) return _deny('Sign in is required.');
    return _updateRequest(jobId, {
      'rescheduleProposal': {
        'dateTime': Timestamp.fromDate(proposedDateTime),
        'proposedBy': userId,
        'proposedAt': FieldValue.serverTimestamp(),
      },
      'updatedAt': FieldValue.serverTimestamp(),
    });
  }

  Job? getJobById(String id) => (_assignedJobs[id] ?? _incomingJobs[id])
      ?.withPrivateDetails(_privateDetails[id]);

  Future<bool> _updateRequest(
    String jobId,
    Map<String, dynamic> fields,
  ) async {
    if (_uid == null) return _deny('Sign in is required.');
    try {
      await FirebaseFirestore.instance
          .collection('service_requests')
          .doc(jobId)
          .update(fields);
      _errorMessage = null;
      return true;
    } on FirebaseException catch (error) {
      return _deny(error.message ?? 'Could not update this service request.');
    }
  }

  bool _deny(String message) {
    _errorMessage = message;
    notifyListeners();
    return false;
  }

  void _setError(String message) {
    _errorMessage = message;
    debugPrint(message);
    notifyListeners();
  }

  @override
  void dispose() {
    _clearPrivateDetails();
    unawaited(_authSubscription?.cancel());
    unawaited(_partnerSubscription?.cancel());
    unawaited(_assignedSubscription?.cancel());
    unawaited(_incomingSubscription?.cancel());
    super.dispose();
  }
}
