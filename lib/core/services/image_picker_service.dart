import 'dart:io';

import 'package:file_selector/file_selector.dart';
import 'package:flutter/foundation.dart';

import 'cloudinary_service.dart';

/// Service for handling image picking and uploading
class ImagePickerService {
  /// Pick and upload business logo
  static Future<String?> pickAndUploadBusinessLogo({
    required String businessId,
    String? title,
    String? initialDirectory,
  }) async {
    try {
      final imageFile = await _pickImageFile(
        title: title ?? 'Select Business Logo',
        initialDirectory: initialDirectory,
      );

      if (imageFile == null) return null;

      final uploadedUrl = await CloudinaryService.uploadBusinessLogo(
        logoFile: imageFile,
        businessId: businessId,
      );

      return uploadedUrl;
    } catch (e) {
      if (kDebugMode) {
        print('Error picking/uploading business logo: $e');
      }
      return null;
    }
  }

  /// Pick and upload worker profile image
  static Future<String?> pickAndUploadWorkerProfileImage({
    required String workerId,
    String? title,
    String? initialDirectory,
  }) async {
    try {
      final imageFile = await _pickImageFile(
        title: title ?? 'Select Profile Picture',
        initialDirectory: initialDirectory,
      );

      if (imageFile == null) return null;

      final uploadedUrl = await CloudinaryService.uploadWorkerProfileImage(
        imageFile: imageFile,
        workerId: workerId,
      );

      return uploadedUrl;
    } catch (e) {
      if (kDebugMode) {
        print('Error picking/uploading worker profile image: $e');
      }
      return null;
    }
  }

  /// Pick and upload portfolio image
  static Future<String?> pickAndUploadPortfolioImage({
    required String workerId,
    String? title,
    String? initialDirectory,
  }) async {
    try {
      final imageFile = await _pickImageFile(
        title: title ?? 'Select Portfolio Image',
        initialDirectory: initialDirectory,
      );

      if (imageFile == null) return null;

      final uploadedUrl = await CloudinaryService.uploadPortfolioImage(
        imageFile: imageFile,
        workerId: workerId,
      );

      return uploadedUrl;
    } catch (e) {
      if (kDebugMode) {
        print('Error picking/uploading portfolio image: $e');
      }
      return null;
    }
  }

  /// Pick multiple portfolio images
  static Future<List<String>> pickAndUploadMultiplePortfolioImages({
    required String workerId,
    String? title,
    String? initialDirectory,
  }) async {
    final uploadedUrls = <String>[];

    try {
      final imageFiles = await _pickMultipleImageFiles(
        title: title ?? 'Select Portfolio Images',
        initialDirectory: initialDirectory,
      );

      if (imageFiles.isEmpty) return uploadedUrls;

      for (final imageFile in imageFiles) {
        final uploadedUrl = await CloudinaryService.uploadPortfolioImage(
          imageFile: imageFile,
          workerId: workerId,
        );

        if (uploadedUrl != null) {
          uploadedUrls.add(uploadedUrl);
        }
      }

      return uploadedUrls;
    } catch (e) {
      if (kDebugMode) {
        print('Error picking/uploading multiple portfolio images: $e');
      }
      return uploadedUrls;
    }
  }

  /// Pick a single image file
  static Future<File?> _pickImageFile({
    String? title,
    String? initialDirectory,
  }) async {
    try {
      const typeGroup = XTypeGroup(
        label: 'images',
        extensions: <String>['jpg', 'jpeg', 'png', 'gif', 'webp'],
        uniformTypeIdentifiers: <String>[
          'public.image',
        ],
      );

      final file = await openFile(
        acceptedTypeGroups: <XTypeGroup>[typeGroup],
        initialDirectory: initialDirectory,
        confirmButtonText: 'Select',
      );

      if (file != null) {
        return File(file.path);
      }

      return null;
    } catch (e) {
      if (kDebugMode) {
        print('Error picking image: $e');
      }
      return null;
    }
  }

  /// Pick multiple image files
  static Future<List<File>> _pickMultipleImageFiles({
    String? title,
    String? initialDirectory,
  }) async {
    try {
      const typeGroup = XTypeGroup(
        label: 'images',
        extensions: <String>['jpg', 'jpeg', 'png', 'gif', 'webp'],
        uniformTypeIdentifiers: <String>[
          'public.image',
        ],
      );

      final files = await openFiles(
        acceptedTypeGroups: <XTypeGroup>[typeGroup],
        initialDirectory: initialDirectory,
        confirmButtonText: 'Select',
      );

      return files.map((file) => File(file.path)).toList();
    } catch (e) {
      if (kDebugMode) {
        print('Error picking multiple images: $e');
      }
      return [];
    }
  }

  /// Validate image file
  static Future<String?> validateImageFile(File file) async {
    try {
      // Check file size (max 10MB)
      final fileSizeInBytes = await file.length();
      const maxSizeInBytes = 10 * 1024 * 1024; // 10MB

      if (fileSizeInBytes > maxSizeInBytes) {
        return 'Image size must be less than 10MB';
      }

      // Check file extension
      final extension = file.path.split('.').last.toLowerCase();
      const allowedExtensions = ['jpg', 'jpeg', 'png', 'gif', 'webp'];

      if (!allowedExtensions.contains(extension)) {
        return 'Unsupported file type. Allowed types: ${allowedExtensions.join(", ")}';
      }

      return null; // Valid
    } catch (e) {
      if (kDebugMode) {
        print('Error validating image: $e');
      }
      return 'Error validating image';
    }
  }
}
