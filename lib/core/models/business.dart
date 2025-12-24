import 'package:flutter/foundation.dart';
import '../utils/image_url_optimizer.dart';

@immutable
class BusinessLocation {
  const BusinessLocation({
    required this.latitude,
    required this.longitude,
    required this.formattedAddress,
    required this.line1,
    required this.address,
    required this.city,
    required this.state,
    required this.postalCode,
    required this.country,
    this.allowedRadius = 150,
    this.notes,
    this.timezone,
    this.isActive = true,
  });

  final double latitude;
  final double longitude;
  final String formattedAddress;
  final String line1;
  final String address;
  final String city;
  final String state;
  final String postalCode;
  final String country;
  final double allowedRadius;
  final String? notes;
  final String? timezone;
  final bool isActive;

  String get displayAddress => formattedAddress;

  String get shortAddress {
    final parts = formattedAddress.split(',');
    if (parts.length >= 2) {
      return '${parts[parts.length - 2].trim()}, ${parts[parts.length - 1].trim()}';
    }
    return formattedAddress;
  }

  factory BusinessLocation.fromJson(Map<String, dynamic> json) {
    return BusinessLocation(
      latitude: _toDouble(json['latitude']) ?? 0.0,
      longitude: _toDouble(json['longitude']) ?? 0.0,
      formattedAddress: _toString(json['formattedAddress']) ?? '',
      line1: _toString(json['line1']) ?? '',
      address: _toString(json['address']) ?? '',
      city: _toString(json['city']) ?? '',
      state: _toString(json['state']) ?? '',
      postalCode: _toString(json['postalCode']) ?? '',
      country: _toString(json['country']) ?? '',
      allowedRadius: _toDouble(json['allowedRadius']) ?? 150.0,
      notes: _toString(json['notes']),
      timezone: _toString(json['timezone']),
      isActive: json['isActive'] as bool? ?? true,
    );
  }

  Map<String, dynamic> toJson() => {
        'latitude': latitude,
        'longitude': longitude,
        'formattedAddress': formattedAddress,
        'line1': line1,
        'address': address,
        'city': city,
        'state': state,
        'postalCode': postalCode,
        'country': country,
        'allowedRadius': allowedRadius,
        if (notes != null) 'notes': notes,
        if (timezone != null) 'timezone': timezone,
        'isActive': isActive,
      };

  static BusinessLocation? fromDynamic(dynamic value) {
    final map = _asMap(value);
    if (map == null) return null;
    return BusinessLocation.fromJson(map);
  }
}

@immutable
class BusinessStats {
  const BusinessStats({
    required this.jobsPosted,
    required this.hires,
  });

  final int jobsPosted;
  final int hires;

  factory BusinessStats.fromJson(Map<String, dynamic> json) {
    return BusinessStats(
      jobsPosted: json['jobsPosted'] as int? ?? 0,
      hires: json['hires'] as int? ?? 0,
    );
  }

  Map<String, dynamic> toJson() => {
        'jobsPosted': jobsPosted,
        'hires': hires,
      };

  BusinessStats copyWith({
    int? jobsPosted,
    int? hires,
  }) {
    return BusinessStats(
      jobsPosted: jobsPosted ?? this.jobsPosted,
      hires: hires ?? this.hires,
    );
  }
}

@immutable
class Business {
  const Business({
    required this.id,
    required this.name,
    this.description,
    this.type,
    this.phone,
    this.email,
    this.location,
    required this.isActive,
    this.logo,
    this.logoSmall,
    this.logoMedium,
    this.stats,
  });

  final String id;
  final String name;
  final String? description;
  final String? type;
  final String? phone;
  final String? email;
  final BusinessLocation? location;
  final bool isActive;
  final String? logo;
  final String? logoSmall;
  final String? logoMedium;
  final BusinessStats? stats;

  String get displayAddress => location?.formattedAddress ?? '';
  bool get hasLocation => location != null;

  factory Business.fromJson(Map<String, dynamic> json) {
    final String? originalLogo = json['logo']?.toString();

    return Business(
      id: json['_id']?.toString() ?? json['id']?.toString() ?? '',
      name: json['name']?.toString() ?? '',
      description: json['description']?.toString(),
      type: json['type']?.toString(),
      phone: json['phone']?.toString(),
      email: json['email']?.toString(),
      location: BusinessLocation.fromDynamic(json['location']),
      isActive: json['isActive'] == true,
      logo: originalLogo,
      logoSmall: json['logoSmall']?.toString() ??
          (originalLogo != null
              ? ImageUrlOptimizer.optimizeUrl(
                  originalLogo, ImageContext.companyLogoSmall)
              : null),
      logoMedium: json['logoMedium']?.toString() ??
          (originalLogo != null
              ? ImageUrlOptimizer.optimizeUrl(
                  originalLogo, ImageContext.companyLogoLarge)
              : null),
      stats: json['stats'] != null
          ? BusinessStats.fromJson(json['stats'] as Map<String, dynamic>)
          : null,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'name': name,
      if (description != null) 'description': description,
      if (type != null) 'type': type,
      if (phone != null) 'phone': phone,
      if (email != null) 'email': email,
      if (location != null) 'location': location!.toJson(),
      'isActive': isActive,
      if (logo != null) 'logo': logo,
      if (logoSmall != null) 'logoSmall': logoSmall,
      if (logoMedium != null) 'logoMedium': logoMedium,
      if (stats != null) 'stats': stats!.toJson(),
    };
  }

  Business copyWith({
    String? id,
    String? name,
    String? description,
    String? type,
    String? phone,
    String? email,
    BusinessLocation? location,
    bool? isActive,
    String? logo,
    String? logoSmall,
    String? logoMedium,
    BusinessStats? stats,
  }) {
    return Business(
      id: id ?? this.id,
      name: name ?? this.name,
      description: description ?? this.description,
      type: type ?? this.type,
      phone: phone ?? this.phone,
      email: email ?? this.email,
      location: location ?? this.location,
      isActive: isActive ?? this.isActive,
      logo: logo ?? this.logo,
      logoSmall: logoSmall ?? this.logoSmall,
      logoMedium: logoMedium ?? this.logoMedium,
      stats: stats ?? this.stats,
    );
  }
}

double? _toDouble(dynamic value) {
  if (value == null) return null;
  if (value is num) return value.toDouble();
  return double.tryParse(value.toString());
}

String? _toString(dynamic value) {
  if (value == null) return null;
  final result = value.toString().trim();
  return result.isEmpty ? null : result;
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
