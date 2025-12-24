import 'package:flutter/material.dart';

import '../utils/image_url_optimizer.dart';
import 'enums.dart' show JobStatus, ApplicationStatus;
import 'metrics.dart';

enum ShiftStatus { assigned, swapRequested, swapPending, swapped }

enum SwapRequestStatus { pending, approved, rejected }

@immutable
class JobOvertime {
  const JobOvertime({
    this.allowed = false,
    this.rateMultiplier = 1.5,
  });

  final bool allowed;
  final double rateMultiplier;

  factory JobOvertime.fromJson(Map<String, dynamic> json) {
    return JobOvertime(
      allowed: json['allowed'] == true,
      rateMultiplier: _toDouble(json['rateMultiplier']) ?? 1.5,
    );
  }

  Map<String, dynamic> toJson() => {
        'allowed': allowed,
        'rateMultiplier': rateMultiplier,
      };
}

@immutable
class JobLocation {
  const JobLocation({
    required this.latitude,
    required this.longitude,
    required this.formattedAddress,
    this.allowedRadius = 150,
    String? label,
    String? location,
    String? line1,
  });

  final double latitude;
  final double longitude;
  final String formattedAddress;
  final double allowedRadius;

  // No need for fullAddress getter since formattedAddress is required
  String get address => formattedAddress;

  // For backward compatibility with UI code
  String get shortAddress {
    // Extract city and state from formattedAddress if possible
    final parts = formattedAddress.split(',');
    if (parts.length >= 2) {
      return '${parts[parts.length - 2].trim()}, ${parts[parts.length - 1].trim()}';
    }
    return formattedAddress;
  }

  factory JobLocation.fromJson(Map<String, dynamic> json) {
    return JobLocation(
      latitude: _toDouble(json['latitude']) ?? 0.0,
      longitude: _toDouble(json['longitude']) ?? 0.0,
      formattedAddress: _toString(json['formattedAddress']) ?? '',
      allowedRadius: _toDouble(json['allowedRadius']) ?? 150.0,
    );
  }

  Map<String, dynamic> toJson() => {
        'latitude': latitude,
        'longitude': longitude,
        'formattedAddress': formattedAddress,
        'allowedRadius': allowedRadius,
      };

  static JobLocation? fromDynamic(dynamic value) {
    final map = _asMap(value);
    if (map == null) return null;
    return JobLocation.fromJson(map);
  }
}

@immutable
class JobMetrics {
  const JobMetrics({
    Metrics? metrics,
  }) : metrics = metrics ?? const Metrics();

  final Metrics metrics;

  factory JobMetrics.fromJson(Map<String, dynamic> json) {
    return JobMetrics(
      metrics: Metrics.fromJson(json),
    );
  }

  Map<String, dynamic> toJson() => metrics.toJson();

  JobMetrics copyWith({Metrics? metrics}) {
    return JobMetrics(
      metrics: metrics ?? this.metrics,
    );
  }
}

@immutable
class JobPosting {
  const JobPosting({
    required this.id,
    required this.title,
    required this.description,
    required this.employerId,
    required this.businessId,
    required this.hourlyRate,
    required this.scheduleStart,
    required this.scheduleEnd,
    required this.formattedAddress,
    required this.recurrence,
    required this.overtime,
    required this.urgency,
    required this.tags,
    required this.workDays,
    required this.isVerificationRequired,
    required this.status,
    required this.postedAt,
    this.isPublished = false,
    this.publishStatus = 'ready_to_publish',
    this.publishActionRequired = false,
    this.metrics = const JobMetrics(),
    this.distanceMiles,
    this.hasApplied = false,
    this.premiumRequired = false,
    this.locationSummary,
    this.location,
    this.applicantsCount = 0,
    this.businessName = '',
    this.businessAddress = '',
    this.employerName,
    this.employerEmail,
    this.businessLogoSmall,
    this.businessLogoMedium,
    this.employerAvatarSmall,
    this.employerAvatarMedium,
    this.createdById,
    this.createdByName,
    this.createdByEmail,
    this.createdByTag,
  });

  final String id;
  final String title;
  final String description;
  final String employerId;
  final String businessId;
  final double hourlyRate;
  final DateTime scheduleStart;
  final DateTime scheduleEnd;
  final String recurrence;
  final JobOvertime overtime;
  final String urgency;
  final List<String> tags;
  final List<String> workDays;
  final bool isVerificationRequired;
  final JobStatus status;
  final DateTime postedAt;
  final bool isPublished;
  final String publishStatus;
  final bool publishActionRequired;
  final JobMetrics metrics;
  final double? distanceMiles;
  final bool hasApplied;
  final bool premiumRequired;
  final String? locationSummary;
  final JobLocation? location;
  final int applicantsCount;
  final String businessName;
  final String formattedAddress;
  final String businessAddress;
  final String? employerName;
  final String? employerEmail;
  final String? businessLogoSmall;
  final String? businessLogoMedium;
  final String? employerAvatarSmall;
  final String? employerAvatarMedium;
  final String? createdById;
  final String? createdByName;
  final String? createdByEmail;
  final String? createdByTag;

  Duration get shiftDuration => scheduleEnd.difference(scheduleStart);

  JobPosting copyWith({
    String? id,
    String? title,
    String? description,
    String? employerId,
    String? businessId,
    double? hourlyRate,
    DateTime? scheduleStart,
    DateTime? scheduleEnd,
    String? recurrence,
    JobOvertime? overtime,
    String? urgency,
    List<String>? tags,
    List<String>? workDays,
    bool? isVerificationRequired,
    JobStatus? status,
    DateTime? postedAt,
    bool? isPublished,
    String? publishStatus,
    bool? publishActionRequired,
    JobMetrics? metrics,
    double? distanceMiles,
    bool? hasApplied,
    bool? premiumRequired,
    String? locationSummary,
    JobLocation? location,
    int? applicantsCount,
    String? businessName,
    String? formattedAddress,
    String? businessAddress,
    String? employerName,
    String? employerEmail,
    String? businessLogoSmall,
    String? businessLogoMedium,
    String? employerAvatarSmall,
    String? employerAvatarMedium,
    String? createdById,
    String? createdByName,
    String? createdByEmail,
    String? createdByTag,
  }) {
    return JobPosting(
      id: id ?? this.id,
      title: title ?? this.title,
      description: description ?? this.description,
      employerId: employerId ?? this.employerId,
      businessId: businessId ?? this.businessId,
      hourlyRate: hourlyRate ?? this.hourlyRate,
      scheduleStart: scheduleStart ?? this.scheduleStart,
      scheduleEnd: scheduleEnd ?? this.scheduleEnd,
      recurrence: recurrence ?? this.recurrence,
      overtime: overtime ?? this.overtime,
      urgency: urgency ?? this.urgency,
      tags: tags ?? this.tags,
      workDays: workDays ?? this.workDays,
      isVerificationRequired:
          isVerificationRequired ?? this.isVerificationRequired,
      status: status ?? this.status,
      postedAt: postedAt ?? this.postedAt,
      isPublished: isPublished ?? this.isPublished,
      publishStatus: publishStatus ?? this.publishStatus,
      publishActionRequired:
          publishActionRequired ?? this.publishActionRequired,
      metrics: metrics ?? this.metrics,
      distanceMiles: distanceMiles ?? this.distanceMiles,
      hasApplied: hasApplied ?? this.hasApplied,
      premiumRequired: premiumRequired ?? this.premiumRequired,
      locationSummary: locationSummary ?? this.locationSummary,
      location: location ?? this.location,
      applicantsCount: applicantsCount ?? this.applicantsCount,
      businessName: businessName ?? this.businessName,
      businessAddress: businessAddress ?? this.businessAddress,
      formattedAddress: formattedAddress ?? this.formattedAddress,
      employerName: employerName ?? this.employerName,
      employerEmail: employerEmail ?? this.employerEmail,
      businessLogoSmall: businessLogoSmall ?? this.businessLogoSmall,
      businessLogoMedium: businessLogoMedium ?? this.businessLogoMedium,
      employerAvatarSmall: employerAvatarSmall ?? this.employerAvatarSmall,
      employerAvatarMedium: employerAvatarMedium ?? this.employerAvatarMedium,
      createdById: createdById ?? this.createdById,
      createdByName: createdByName ?? this.createdByName,
      createdByEmail: createdByEmail ?? this.createdByEmail,
      createdByTag: createdByTag ?? this.createdByTag,
    );
  }

  factory JobPosting.fromJson(Map<String, dynamic> json) {
    final businessData = _asMap(json['business']) ??
        _asMap(json['businessDetails']) ??
        const <String, dynamic>{};
    final employerData = _asMap(json['employer']) ??
        _asMap(json['employerDetails']) ??
        const <String, dynamic>{};
    final createdByData = _asMap(json['createdBy']) ??
        _asMap(json['createdByDetails']) ??
        const <String, dynamic>{};

    final location = JobLocation.fromDynamic(json['location']) ??
        JobLocation.fromDynamic(businessData['location']);
    final formattedAddress = _firstNonEmpty([
          json['formattedAddress'],
          location?.formattedAddress,
          json['businessAddress'],
          businessData['address'],
        ]) ??
        '';

    final locationSummary =
        _firstNonEmpty([json['locationSummary'], formattedAddress]);

    final businessAddress = _firstNonEmpty([
          json['businessAddress'],
          formattedAddress,
          businessData['address'],
        ]) ??
        '';

    final String? originalBusinessLogo = _toString(businessData['logo']);
    final String? originalEmployerAvatar =
        _toString(employerData['profilePicture']);

    final overtimeData = _asMap(json['overtime']);
    final schedule = _asMap(json['schedule']);

    final scheduleStart = _firstDate(
      [
        schedule?['startDate'],
        json['scheduleStart'],
        json['startDate'],
        json['start'],
      ],
      fallback: DateTime.now(),
    );
    final scheduleEnd = _firstDate(
      [
        schedule?['endDate'],
        json['scheduleEnd'],
        json['endDate'],
        json['end'],
      ],
      fallback: scheduleStart.add(const Duration(hours: 4)),
    );

    final resolvedId = _toString(json['_id']) ?? _toString(json['id']) ?? '';

    return JobPosting(
      id: resolvedId.isNotEmpty ? resolvedId : (_toString(json['title']) ?? ''),
      title: _toString(json['title']) ?? '',
      description: _toString(json['description']) ?? '',
      formattedAddress: formattedAddress,
      employerId: _firstNonEmpty([
            json['employerId'],
            employerData['_id'],
            employerData['id'],
            json['employer'],
          ]) ??
          '',
      businessId: _firstNonEmpty([
            json['businessId'],
            businessData['_id'],
            businessData['id'],
            json['business'],
          ]) ??
          '',
      hourlyRate: _toDouble(json['hourlyRate']) ?? 0,
      scheduleStart: scheduleStart,
      scheduleEnd: scheduleEnd,
      recurrence: _firstNonEmpty([
            schedule?['recurrence'],
            json['recurrence'],
          ]) ??
          'one-time',
      overtime: overtimeData != null
          ? JobOvertime.fromJson(overtimeData)
          : const JobOvertime(),
      urgency: _toString(json['urgency']) ?? 'medium',
      tags: _stringList(json['tags']),
      workDays: _mergeStringLists(
        schedule?['workDays'],
        json['workDays'],
      ),
      isVerificationRequired: json['verificationRequired'] == true ||
          json['isVerificationRequired'] == true,
      status: JobStatus.fromString(_toString(json['status']) ?? 'active'),
      postedAt: _firstDate(
        [json['createdAt'], json['postedAt']],
        fallback: DateTime.now(),
      ),
      isPublished: json['isPublished'] == true,
      publishStatus: _toString(json['publishStatus']) ?? 'ready_to_publish',
      publishActionRequired: json['publishActionRequired'] == true,
      metrics: json['metrics'] is Map<String, dynamic>
          ? JobMetrics.fromJson(json['metrics'] as Map<String, dynamic>)
          : const JobMetrics(),
      distanceMiles: _toDouble(json['distanceMiles']),
      hasApplied: json['hasApplied'] == true,
      premiumRequired: json['premiumRequired'] == true,
      locationSummary: locationSummary,
      location: location,
      applicantsCount: _toInt(json['applicantsCount']) ?? 0,
      businessName: _firstNonEmpty([
            json['businessName'],
            businessData['businessName'],
            businessData['name'],
          ]) ??
          '',
      businessAddress: businessAddress,
      employerName: _firstNonEmpty([
        _composeName(employerData),
        json['employerName'],
        employerData['name'],
      ]),
      employerEmail: _firstNonEmpty([
        json['employerEmail'],
        employerData['email'],
      ]),
      businessLogoSmall: _toString(businessData['logoSmall']) ??
          (originalBusinessLogo != null
              ? ImageUrlOptimizer.optimizeUrl(
                  originalBusinessLogo, ImageContext.companyLogoSmall)
              : null),
      businessLogoMedium: _toString(businessData['logoMedium']) ??
          (originalBusinessLogo != null
              ? ImageUrlOptimizer.optimizeUrl(
                  originalBusinessLogo, ImageContext.companyLogoLarge)
              : null),
      employerAvatarSmall: _toString(employerData['avatarSmall']) ??
          (originalEmployerAvatar != null
              ? ImageUrlOptimizer.optimizeUrl(
                  originalEmployerAvatar, ImageContext.employerAvatar)
              : null),
      employerAvatarMedium: _toString(employerData['avatarMedium']) ??
          (originalEmployerAvatar != null
              ? ImageUrlOptimizer.optimizeUrl(
                  originalEmployerAvatar, ImageContext.employerProfile)
              : null),
      createdById: _firstNonEmpty([
        json['createdById'],
        createdByData['_id'],
        createdByData['id'],
      ]),
      createdByName: _firstNonEmpty([
        json['createdByName'],
        _composeName(createdByData),
      ]),
      createdByEmail: _firstNonEmpty([
        json['createdByEmail'],
        createdByData['email'],
      ]),
      createdByTag: _toString(json['createdByTag']),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'title': title,
      'description': description,
      'employerId': employerId,
      'businessId': businessId,
      'hourlyRate': hourlyRate,
      'scheduleStart': scheduleStart.toIso8601String(),
      'scheduleEnd': scheduleEnd.toIso8601String(),
      'recurrence': recurrence,
      'overtime': overtime.toJson(),
      'urgency': urgency,
      'tags': tags,
      'workDays': workDays,
      'isVerificationRequired': isVerificationRequired,
      'status': status.name,
      'postedAt': postedAt.toIso8601String(),
      'isPublished': isPublished,
      'publishStatus': publishStatus,
      'publishActionRequired': publishActionRequired,
      'metrics': metrics.toJson(),
      'distanceMiles': distanceMiles,
      'hasApplied': hasApplied,
      'premiumRequired': premiumRequired,
      'locationSummary': locationSummary,
      if (location != null) 'location': location!.toJson(),
      'applicantsCount': applicantsCount,
      'businessName': businessName,
      'businessAddress': businessAddress,
      'employerName': employerName,
      'employerEmail': employerEmail,
      'businessLogoSmall': businessLogoSmall,
      'businessLogoMedium': businessLogoMedium,
      'employerAvatarSmall': employerAvatarSmall,
      'employerAvatarMedium': employerAvatarMedium,
      'createdById': createdById,
      'createdByName': createdByName,
      'createdByEmail': createdByEmail,
      'createdByTag': createdByTag,
    };
  }
}

@immutable
class Application {
  const Application({
    required this.id,
    required this.jobId,
    required this.workerId,
    required this.workerName,
    required this.workerExperience,
    required this.workerSkills,
    required this.status,
    required this.submittedAt,
    required this.formattedAddress,
    this.note,
    this.employerName,
    this.employerEmail,
    this.businessId,
    this.businessName,
  });

  final String id;
  final String jobId;
  final String workerId;
  final String workerName;
  final String workerExperience;
  final List<String> workerSkills;
  final ApplicationStatus status;
  final DateTime submittedAt;
  final String formattedAddress;
  final String? note;
  final String? employerName;
  final String? employerEmail;
  final String? businessId;
  final String? businessName;
}

@immutable
class Shift {
  const Shift({
    required this.id,
    required this.jobId,
    required this.workerId,
    required this.start,
    required this.end,
    required this.status,
    required this.canSwap,
    required this.isEligibleForSwap,
    this.locationSummary,
  });

  final String id;
  final String jobId;
  final String workerId;
  final DateTime start;
  final DateTime end;
  final ShiftStatus status;
  final bool canSwap;
  final bool isEligibleForSwap;
  final String? locationSummary;
}

@immutable
class SwapRequestMessage {
  const SwapRequestMessage({
    required this.senderId,
    required this.body,
    required this.sentAt,
  });

  final String senderId;
  final String body;
  final DateTime sentAt;
}

@immutable
class SwapRequest {
  const SwapRequest({
    required this.id,
    required this.shiftId,
    required this.requestorId,
    required this.targetWorkerId,
    required this.status,
    required this.createdAt,
    required this.messages,
  });

  final String id;
  final String shiftId;
  final String requestorId;
  final String targetWorkerId;
  final SwapRequestStatus status;
  final DateTime createdAt;
  final List<SwapRequestMessage> messages;
}

double? _toDouble(dynamic value) {
  if (value == null) return null;
  if (value is num) return value.toDouble();
  return double.tryParse(value.toString());
}

int? _toInt(dynamic value) {
  if (value == null) return null;
  if (value is int) return value;
  if (value is num) return value.toInt();
  return int.tryParse(value.toString());
}

String? _toString(dynamic value) {
  if (value == null) return null;
  final result = value.toString().trim();
  return result.isEmpty ? null : result;
}

List<String> _stringList(dynamic value) {
  if (value is List) {
    return value.map((item) => _toString(item)).whereType<String>().toList();
  }
  if (value is String) {
    return value
        .split(',')
        .map((item) => item.trim())
        .where((item) => item.isNotEmpty)
        .toList();
  }
  return <String>[];
}

List<String> _mergeStringLists(dynamic first, dynamic second) {
  final seen = <String>{};
  final result = <String>[];
  for (final value in [
    ..._stringList(first),
    ..._stringList(second),
  ]) {
    if (seen.add(value)) {
      result.add(value);
    }
  }
  return result;
}

Map<String, dynamic>? _asMap(dynamic value) {
  if (value is Map<String, dynamic>) return value;
  if (value is Map) {
    return value.map(
      (key, dynamic v) => MapEntry(key.toString(), v),
    );
  }
  return null;
}

String? _composeName(Map<String, dynamic>? data) {
  if (data == null) return null;
  final parts = <String>[
    if (_toString(data['firstName']) != null) _toString(data['firstName'])!,
    if (_toString(data['lastName']) != null) _toString(data['lastName'])!,
  ];
  if (parts.isEmpty) {
    return _toString(data['name']);
  }
  return parts.join(' ').trim();
}

String? _firstNonEmpty(Iterable<dynamic> values) {
  for (final value in values) {
    final stringValue = _toString(value);
    if (stringValue != null && stringValue.isNotEmpty) {
      return stringValue;
    }
  }
  return null;
}

DateTime _firstDate(Iterable<dynamic> values, {required DateTime fallback}) {
  for (final value in values) {
    final stringValue = _toString(value);
    if (stringValue != null) {
      final parsed = DateTime.tryParse(stringValue);
      if (parsed != null) return parsed;
    }
  }
  return fallback;
}
