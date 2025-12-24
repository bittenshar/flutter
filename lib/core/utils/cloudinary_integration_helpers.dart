import 'package:flutter/foundation.dart';
import 'package:talent/core/models/business.dart';
import 'package:talent/core/services/cloudinary_service.dart';

/// Extension to Business model for Cloudinary integration
extension CloudinaryBusinessExtension on Business {
  /// Get optimized small logo URL
  String? get optimizedLogoSmall {
    if (logoSmall == null) return null;
    return CloudinaryService.getThumbnailUrl(logoSmall!, size: 80);
  }

  /// Get optimized medium logo URL
  String? get optimizedLogoMedium {
    if (logoMedium == null) return null;
    return CloudinaryService.getPreviewUrl(logoMedium!, size: 200);
  }

  /// Get optimized logo URL with custom size
  String? getOptimizedLogo({int width = 100, int height = 100}) {
    if (logo == null) return null;
    return CloudinaryService.getOptimizedUrl(
      logo!,
      width: width,
      height: height,
      quality: 80,
    );
  }
}

/// Mixin for handling Cloudinary image uploads in AppState classes
mixin CloudinaryUploadMixin {
  /// Handle business logo upload result
  /// Call this after receiving image URL from CloudinaryService
  Future<void> updateBusinessLogo(String businessId, String imageUrl) async {
    try {
      if (kDebugMode) {
        print('📤 Updating business $businessId logo: $imageUrl');
      }
      // Call your API to save the image URL
      // Example:
      // await _businessRepository.updateLogo(businessId, imageUrl);
    } catch (e) {
      if (kDebugMode) {
        print('❌ Error updating business logo: $e');
      }
      rethrow;
    }
  }

  /// Handle worker profile image upload result
  Future<void> updateWorkerProfileImage(
      String workerId, String imageUrl) async {
    try {
      if (kDebugMode) {
        print('📤 Updating worker $workerId profile image: $imageUrl');
      }
      // Call your API to save the image URL
      // Example:
      // await _workerRepository.updateProfileImage(workerId, imageUrl);
    } catch (e) {
      if (kDebugMode) {
        print('❌ Error updating worker profile image: $e');
      }
      rethrow;
    }
  }

  /// Handle portfolio images upload result
  Future<void> updateWorkerPortfolioImages(
      String workerId, List<String> imageUrls) async {
    try {
      if (kDebugMode) {
        print(
            '📤 Updating worker $workerId portfolio with ${imageUrls.length} images');
      }
      // Call your API to save the image URLs
      // Example:
      // await _workerRepository.updatePortfolioImages(workerId, imageUrls);
    } catch (e) {
      if (kDebugMode) {
        print('❌ Error updating worker portfolio images: $e');
      }
      rethrow;
    }
  }
}

/// Example usage in your AppState:
/*
class EmployerAppState extends ChangeNotifier with CloudinaryUploadMixin {
  // ... existing code ...

  // When user uploads business logo
  void onBusinessLogoSelected(String imageUrl) {
    updateBusinessLogo(_currentBusinessId, imageUrl).then((_) {
      notifyListeners();
    }).catchError((e) {
      // Handle error
    });
  }
}

class WorkerAppState extends ChangeNotifier with CloudinaryUploadMixin {
  // ... existing code ...

  // When user uploads profile image
  void onProfileImageSelected(String imageUrl) {
    updateWorkerProfileImage(_currentWorkerId, imageUrl).then((_) {
      notifyListeners();
    }).catchError((e) {
      // Handle error
    });
  }

  // When user uploads portfolio images
  void onPortfolioImagesSelected(List<String> imageUrls) {
    updateWorkerPortfolioImages(_currentWorkerId, imageUrls).then((_) {
      notifyListeners();
    }).catchError((e) {
      // Handle error
    });
  }
}
*/
