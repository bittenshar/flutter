import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;

/// Cloudinary service for uploading and managing images
class CloudinaryService {
  // Cloudinary configuration
  static const String _cloudName =
      'dhruv-cloudinary'; // Replace with your cloud name
  static const String _uploadPreset =
      'talent_preset'; // Replace with your upload preset
  static const String _uploadUrl =
      'https://api.cloudinary.com/v1_1/$_cloudName/image/upload';

  /// Upload image to Cloudinary
  /// Returns the uploaded image URL
  static Future<String?> uploadImage({
    required File imageFile,
    required String folder,
    String? publicId,
    Map<String, dynamic>? additionalParams,
  }) async {
    try {
      final request = http.MultipartRequest('POST', Uri.parse(_uploadUrl));

      // Add the image file
      request.files.add(
        http.MultipartFile(
          'file',
          imageFile.readAsBytes().asStream(),
          imageFile.lengthSync(),
          filename: imageFile.path.split('/').last,
        ),
      );

      // Add upload preset (required for unsigned uploads)
      request.fields['upload_preset'] = _uploadPreset;

      // Add folder
      request.fields['folder'] = folder;

      // Add public ID if provided (for updating existing images)
      if (publicId != null && publicId.isNotEmpty) {
        request.fields['public_id'] = publicId;
      }

      // Add transformation tags
      request.fields['tags'] = 'flutter_app,$folder';

      // Add resource type
      request.fields['resource_type'] = 'auto';

      // Add additional parameters
      if (additionalParams != null) {
        additionalParams.forEach((key, value) {
          request.fields[key] = value.toString();
        });
      }

      // Send request
      final streamedResponse = await request.send();
      final response = await http.Response.fromStream(streamedResponse);

      if (response.statusCode == 200) {
        final jsonResponse = json.decode(response.body);
        final imageUrl = jsonResponse['secure_url'] as String?;

        if (kDebugMode) {
          print('✅ Image uploaded successfully: $imageUrl');
          print('📊 Public ID: ${jsonResponse['public_id']}');
          print(
              '📏 Dimensions: ${jsonResponse['width']}x${jsonResponse['height']}');
        }

        return imageUrl;
      } else {
        if (kDebugMode) {
          print('❌ Upload failed with status: ${response.statusCode}');
          print('Response: ${response.body}');
        }
        return null;
      }
    } catch (e) {
      if (kDebugMode) {
        print('❌ Error uploading image: $e');
      }
      return null;
    }
  }

  /// Upload business logo
  /// Returns the uploaded image URL
  static Future<String?> uploadBusinessLogo({
    required File logoFile,
    required String businessId,
  }) async {
    return uploadImage(
      imageFile: logoFile,
      folder: 'business_logos/$businessId',
      publicId: 'logo',
      additionalParams: {
        'aspect_ratio': '1:1',
        'crop': 'fill',
      },
    );
  }

  /// Upload worker profile image
  /// Returns the uploaded image URL
  static Future<String?> uploadWorkerProfileImage({
    required File imageFile,
    required String workerId,
  }) async {
    return uploadImage(
      imageFile: imageFile,
      folder: 'worker_profiles/$workerId',
      publicId: 'profile_picture',
      additionalParams: {
        'aspect_ratio': '1:1',
        'crop': 'fill',
        'gravity': 'face',
      },
    );
  }

  /// Upload portfolio image
  /// Returns the uploaded image URL
  static Future<String?> uploadPortfolioImage({
    required File imageFile,
    required String workerId,
  }) async {
    final timestamp = DateTime.now().millisecondsSinceEpoch;
    return uploadImage(
      imageFile: imageFile,
      folder: 'worker_portfolio/$workerId',
      publicId: 'portfolio_$timestamp',
    );
  }

  /// Delete image from Cloudinary
  /// Note: This requires API key authentication, which should be done on backend
  static Future<bool> deleteImage({
    required String publicId,
  }) async {
    if (kDebugMode) {
      print('⚠️  Image deletion should be handled by backend for security');
      print('Public ID to delete: $publicId');
    }
    // In production, this should be called from your backend
    return false;
  }

  /// Get optimized image URL with transformations
  static String getOptimizedUrl(
    String imageUrl, {
    int? width,
    int? height,
    int quality = 80,
    String format = 'webp',
  }) {
    if (!imageUrl.contains('cloudinary.com')) {
      return imageUrl;
    }

    try {
      final uri = Uri.parse(imageUrl);
      final pathSegments = uri.pathSegments.toList();
      final uploadIndex = pathSegments.indexOf('upload');

      if (uploadIndex != -1) {
        String transformation = 'q_$quality,f_$format';

        if (width != null && height != null) {
          transformation += ',w_$width,h_$height,c_fill';
        } else if (width != null) {
          transformation += ',w_$width,c_scale';
        } else if (height != null) {
          transformation += ',h_$height,c_scale';
        }

        pathSegments.insert(uploadIndex + 1, transformation);
        return uri.replace(pathSegments: pathSegments).toString();
      }
    } catch (e) {
      if (kDebugMode) {
        print('Error optimizing URL: $e');
      }
    }

    return imageUrl;
  }

  /// Get thumbnail URL
  static String getThumbnailUrl(String imageUrl, {int size = 200}) {
    return getOptimizedUrl(
      imageUrl,
      width: size,
      height: size,
      quality: 75,
    );
  }

  /// Get preview URL
  static String getPreviewUrl(String imageUrl, {int size = 500}) {
    return getOptimizedUrl(
      imageUrl,
      width: size,
      height: size,
      quality: 80,
    );
  }
}
