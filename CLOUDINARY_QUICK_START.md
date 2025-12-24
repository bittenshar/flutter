# Cloudinary Integration - Quick Start

## Configuration

1. Update `/lib/core/services/cloudinary_service.dart`:

```dart
static const String _cloudName = 'your-cloud-name';
static const String _uploadPreset = 'your-upload-preset';
```

## Files Created

### Services
- `lib/core/services/cloudinary_service.dart` - Main upload and optimization service
- `lib/core/services/image_picker_service.dart` - Image picking and validation

### Widgets
- `lib/features/employer/widgets/business_logo_upload_widget.dart` - Business logo upload
- `lib/features/worker/widgets/worker_profile_image_upload_widget.dart` - Worker profile picture
- `lib/features/worker/widgets/portfolio_image_upload_widget.dart` - Portfolio images gallery

### Documentation
- `CLOUDINARY_INTEGRATION_GUIDE.md` - Complete integration guide
- `CLOUDINARY_QUICK_START.md` - This file

## Basic Usage

### Business Logo Upload

```dart
BusinessLogoUploadWidget(
  businessId: business.id,
  onImageUploaded: (url) {
    // Save to backend
    updateBusiness(logo: url);
  },
  initialImageUrl: business.logo,
)
```

### Worker Profile Image Upload

```dart
WorkerProfileImageUploadWidget(
  workerId: worker.id,
  onImageUploaded: (url) {
    // Save to backend
    updateWorkerProfile(profilePictureUrl: url);
  },
  initialImageUrl: worker.profilePicture,
  size: 150,
)
```

### Portfolio Images Upload

```dart
PortfolioImageUploadWidget(
  workerId: worker.id,
  onImagesUploaded: (urls) {
    // Save to backend
    updateWorkerProfile(portfolioImageUrls: urls);
  },
  initialImageUrls: worker.portfolioImages,
  maxImages: 10,
)
```

## Image Optimization

### For List Items (Small Thumbnails)
```dart
Image.network(
  CloudinaryService.getThumbnailUrl(imageUrl, size: 80),
)
```

### For Detail Screens (Larger Previews)
```dart
Image.network(
  CloudinaryService.getPreviewUrl(imageUrl, size: 300),
)
```

### Custom Optimization
```dart
Image.network(
  CloudinaryService.getOptimizedUrl(
    imageUrl,
    width: 200,
    height: 200,
    quality: 85,
    format: 'webp',
  ),
)
```

## Direct Service Usage

### Upload Business Logo
```dart
final logoUrl = await CloudinaryService.uploadBusinessLogo(
  logoFile: File(path),
  businessId: 'business-id',
);
```

### Upload Worker Profile Image
```dart
final profileUrl = await CloudinaryService.uploadWorkerProfileImage(
  imageFile: File(path),
  workerId: 'worker-id',
);
```

### Upload Portfolio Image
```dart
final portfolioUrl = await CloudinaryService.uploadPortfolioImage(
  imageFile: File(path),
  workerId: 'worker-id',
);
```

## Supported Formats
- JPG, JPEG, PNG, GIF, WebP
- Maximum size: 10MB per image

## Folder Structure in Cloudinary

```
business_logos/
  ├── business-id-1/
  │   └── logo
  ├── business-id-2/
  │   └── logo
  
worker_profiles/
  ├── worker-id-1/
  │   └── profile_picture
  
worker_portfolio/
  ├── worker-id-1/
  │   ├── portfolio_1702000000000
  │   ├── portfolio_1702000001000
```

## Error Handling

All upload functions return `null` on failure:

```dart
final url = await CloudinaryService.uploadBusinessLogo(
  logoFile: file,
  businessId: id,
);

if (url == null) {
  // Handle upload failure
  showError('Upload failed. Please try again.');
} else {
  // Success
  updateUI(url);
}
```

## Validation

```dart
final error = await ImagePickerService.validateImageFile(file);
if (error != null) {
  print('Validation failed: $error');
}
```

## Environment Variables (Optional)

For better security, you can store configuration in environment variables:

```dart
// In your main.dart or config file
const String cloudinaryName = String.fromEnvironment('CLOUDINARY_NAME');
const String uploadPreset = String.fromEnvironment('UPLOAD_PRESET');
```

Run with:
```bash
flutter run --dart-define=CLOUDINARY_NAME=your-cloud-name \
            --dart-define=UPLOAD_PRESET=your-preset
```

## Troubleshooting

| Issue | Solution |
|-------|----------|
| 401 Unauthorized | Check upload preset is "Unsigned" |
| Upload timeout | Increase timeout, check file size |
| Image not found (404) | Verify URL is HTTPS, check cloud name |
| Pixelated images | Reduce quality parameter or upload higher res |
| Upload fails silently | Check app logs, network connection |

## Next Steps

1. Update Cloudinary configuration with your credentials
2. Integrate widgets into employer and worker profile screens
3. Update API calls to save image URLs to backend
4. Test uploads with different image sizes and formats
5. Monitor upload performance and adjust quality settings

## Additional Resources

- Full guide: `CLOUDINARY_INTEGRATION_GUIDE.md`
- Cloudinary docs: https://cloudinary.com/documentation
- Flutter file picker: https://pub.dev/packages/file_selector
