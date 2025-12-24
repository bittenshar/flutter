# Cloudinary Integration Guide

This guide explains how to integrate Cloudinary for business logos and worker profile images in the Talent Flutter app.

## Setup Instructions

### 1. Cloudinary Account Setup

1. Sign up at [https://cloudinary.com](https://cloudinary.com)
2. Get your **Cloud Name** from the dashboard
3. Create an **Upload Preset** (Settings → Upload → Add upload preset)
   - Set to "Unsigned" for client-side uploads
   - Name it something like `talent_preset`

### 2. Update Configuration

Update `/lib/core/services/cloudinary_service.dart`:

```dart
static const String _cloudName = 'your-cloud-name'; // From Cloudinary dashboard
static const String _uploadPreset = 'your-upload-preset'; // Your upload preset name
```

### 3. Security Considerations

For production, you should:

- Use a backend server to handle signed uploads instead of unsigned uploads
- Never expose API keys or secrets in client-side code
- Implement rate limiting to prevent abuse
- Validate file sizes and types on the server

### 4. File Structure

The implementation creates the following folder structure in Cloudinary:

```
business_logos/
  └── {businessId}/
      └── logo (the actual image)

worker_profiles/
  └── {workerId}/
      └── profile_picture (the actual image)

worker_portfolio/
  └── {workerId}/
      └── portfolio_{timestamp} (multiple images)
```

## API Reference

### CloudinaryService

Main service for uploading and managing images on Cloudinary.

#### Methods

##### `uploadImage()`
Generic image upload method.

```dart
static Future<String?> uploadImage({
  required File imageFile,
  required String folder,
  String? publicId,
  Map<String, dynamic>? additionalParams,
})
```

**Parameters:**
- `imageFile`: The image file to upload
- `folder`: Cloudinary folder path (e.g., `business_logos/123`)
- `publicId`: Optional public ID for the image
- `additionalParams`: Additional Cloudinary parameters

**Returns:** The secure HTTPS URL of the uploaded image, or null if upload fails

##### `uploadBusinessLogo()`
Upload a business logo with automatic optimization.

```dart
static Future<String?> uploadBusinessLogo({
  required File logoFile,
  required String businessId,
})
```

**Parameters:**
- `logoFile`: The logo file to upload
- `businessId`: The business ID (used to create folder structure)

**Returns:** The URL of the uploaded logo

##### `uploadWorkerProfileImage()`
Upload a worker profile picture with face-focused optimization.

```dart
static Future<String?> uploadWorkerProfileImage({
  required File imageFile,
  required String workerId,
})
```

**Parameters:**
- `imageFile`: The profile image file
- `workerId`: The worker ID (used to create folder structure)

**Returns:** The URL of the uploaded profile image

##### `uploadPortfolioImage()`
Upload a single portfolio image.

```dart
static Future<String?> uploadPortfolioImage({
  required File imageFile,
  required String workerId,
})
```

**Parameters:**
- `imageFile`: The portfolio image file
- `workerId`: The worker ID (used to create folder structure)

**Returns:** The URL of the uploaded portfolio image

##### `getOptimizedUrl()`
Get an optimized image URL with transformations.

```dart
static String getOptimizedUrl(
  String imageUrl, {
  int? width,
  int? height,
  int quality = 80,
  String format = 'webp',
})
```

**Parameters:**
- `imageUrl`: Original Cloudinary image URL
- `width`: Optional width for resizing
- `height`: Optional height for resizing
- `quality`: JPEG quality (1-100), default 80
- `format`: Image format (webp, jpg, png), default webp

**Returns:** Optimized image URL with transformations

##### `getThumbnailUrl()` & `getPreviewUrl()`
Convenience methods for common sizes.

```dart
static String getThumbnailUrl(String imageUrl, {int size = 200})
static String getPreviewUrl(String imageUrl, {int size = 500})
```

### ImagePickerService

Service for selecting and uploading images.

#### Methods

##### `pickAndUploadBusinessLogo()`
Let user pick and upload a business logo.

```dart
static Future<String?> pickAndUploadBusinessLogo({
  required String businessId,
  String? title,
  String? initialDirectory,
})
```

##### `pickAndUploadWorkerProfileImage()`
Let user pick and upload a profile picture.

```dart
static Future<String?> pickAndUploadWorkerProfileImage({
  required String workerId,
  String? title,
  String? initialDirectory,
})
```

##### `pickAndUploadPortfolioImage()` & `pickAndUploadMultiplePortfolioImages()`
Pick and upload portfolio images.

```dart
static Future<String?> pickAndUploadPortfolioImage({...})
static Future<List<String>> pickAndUploadMultiplePortfolioImages({...})
```

## UI Widgets

### BusinessLogoUploadWidget

Display and manage business logo uploads.

```dart
BusinessLogoUploadWidget(
  businessId: 'business-123',
  onImageUploaded: (url) {
    print('Logo uploaded: $url');
  },
  initialImageUrl: 'https://...',
)
```

### WorkerProfileImageUploadWidget

Circular profile image upload with camera overlay.

```dart
WorkerProfileImageUploadWidget(
  workerId: 'worker-456',
  onImageUploaded: (url) {
    print('Profile image updated: $url');
  },
  initialImageUrl: 'https://...',
  size: 150,
)
```

### PortfolioImageUploadWidget

Grid gallery for multiple portfolio images.

```dart
PortfolioImageUploadWidget(
  workerId: 'worker-456',
  onImagesUploaded: (urls) {
    print('Portfolio images: $urls');
  },
  initialImageUrls: [...],
  maxImages: 10,
)
```

## Integration Examples

### Example 1: Business Profile Setup

```dart
class BusinessProfileForm extends StatefulWidget {
  final Business business;
  
  @override
  State<BusinessProfileForm> createState() => _BusinessProfileFormState();
}

class _BusinessProfileFormState extends State<BusinessProfileForm> {
  late String _logoUrl;
  
  @override
  void initState() {
    super.initState();
    _logoUrl = widget.business.logo ?? '';
  }
  
  Future<void> _updateBusinessLogo(String newLogoUrl) async {
    setState(() => _logoUrl = newLogoUrl);
    // Save to your backend
    await businessService.updateBusiness(
      id: widget.business.id,
      logoUrl: newLogoUrl,
    );
  }
  
  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        BusinessLogoUploadWidget(
          businessId: widget.business.id,
          onImageUploaded: _updateBusinessLogo,
          initialImageUrl: _logoUrl,
        ),
        const SizedBox(height: 16),
        // ... other form fields
      ],
    );
  }
}
```

### Example 2: Worker Profile Setup

```dart
class WorkerProfileSetup extends StatefulWidget {
  final String workerId;
  
  @override
  State<WorkerProfileSetup> createState() => _WorkerProfileSetupState();
}

class _WorkerProfileSetupState extends State<WorkerProfileSetup> {
  late String _profileImageUrl;
  late List<String> _portfolioUrls;
  
  @override
  void initState() {
    super.initState();
    _profileImageUrl = '';
    _portfolioUrls = [];
  }
  
  Future<void> _updateProfileImage(String newUrl) async {
    setState(() => _profileImageUrl = newUrl);
    // Save to backend
    await workerService.updateProfile(
      workerId: widget.workerId,
      profilePictureUrl: newUrl,
    );
  }
  
  Future<void> _updatePortfolioImages(List<String> newUrls) async {
    setState(() => _portfolioUrls = newUrls);
    // Save to backend
    await workerService.updateProfile(
      workerId: widget.workerId,
      portfolioImageUrls: newUrls,
    );
  }
  
  @override
  Widget build(BuildContext context) {
    return ListView(
      children: [
        // Profile Image Upload
        Center(
          child: WorkerProfileImageUploadWidget(
            workerId: widget.workerId,
            onImageUploaded: _updateProfileImage,
            initialImageUrl: _profileImageUrl,
            size: 150,
          ),
        ),
        const SizedBox(height: 32),
        
        // Portfolio Images Upload
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: PortfolioImageUploadWidget(
            workerId: widget.workerId,
            onImagesUploaded: _updatePortfolioImages,
            initialImageUrls: _portfolioUrls,
            maxImages: 10,
          ),
        ),
      ],
    );
  }
}
```

### Example 3: Image Display with Optimization

```dart
// Display optimized business logo
Image.network(
  CloudinaryService.getThumbnailUrl(logoUrl),
  width: 80,
  height: 80,
  fit: BoxFit.cover,
)

// Display optimized worker profile image
Image.network(
  CloudinaryService.getPreviewUrl(profileImageUrl),
  width: 200,
  height: 200,
)
```

## Validation

### File Size Validation

```dart
final validationError = await ImagePickerService.validateImageFile(file);
if (validationError != null) {
  print('Validation error: $validationError');
}
```

Supported formats: JPG, JPEG, PNG, GIF, WebP
Max size: 10MB

## Error Handling

```dart
try {
  final uploadedUrl = await CloudinaryService.uploadBusinessLogo(
    logoFile: imageFile,
    businessId: businessId,
  );
  
  if (uploadedUrl == null) {
    print('Upload failed - check network and file size');
  }
} catch (e) {
  print('Error: $e');
}
```

## Best Practices

1. **Always validate files before upload**
   - Check file size (max 10MB)
   - Verify file type
   - Show loading indicators

2. **Use optimized URLs for display**
   - Use `getThumbnailUrl()` for lists
   - Use `getPreviewUrl()` for details
   - This reduces bandwidth and improves performance

3. **Handle failures gracefully**
   - Show user-friendly error messages
   - Provide retry options
   - Log detailed errors for debugging

4. **Optimize images on upload**
   - Business logos use 1:1 aspect ratio with face gravity
   - Portfolio images are uploaded with automatic compression
   - Transformations are applied server-side

5. **Security**
   - Use backend for signed uploads in production
   - Implement rate limiting
   - Validate all uploads on the backend

## Troubleshooting

### Upload fails with 401 error
- Check that `_uploadPreset` is set to "Unsigned"
- Verify the upload preset name matches exactly
- Check that the Cloud Name is correct

### Images don't display after upload
- Verify the returned URL is valid
- Check that the URL is accessible from your app
- Make sure HTTPS is being used (not HTTP)

### Images appear pixelated or blurry
- Adjust quality parameter in `getOptimizedUrl()`
- Upload higher resolution source images
- Use `getThumbnailUrl()` for small displays

## Backend Integration (Recommended for Production)

For production applications, implement signed uploads on your backend:

```dart
// Frontend
Future<String?> uploadWithSignedUrl({
  required File imageFile,
  required String signedUrl,
  required Map<String, String> signature,
}) async {
  final request = http.MultipartRequest('POST', Uri.parse(signedUrl));
  request.files.add(http.MultipartFile(
    'file',
    imageFile.readAsBytes().asStream(),
    imageFile.lengthSync(),
  ));
  
  signature.forEach((key, value) {
    request.fields[key] = value;
  });
  
  final response = await request.send();
  // Handle response...
}
```

Your backend would generate the signature and ensure proper security controls.

## Testing

```dart
void main() {
  test('CloudinaryService optimizes URLs correctly', () {
    final url = 'https://res.cloudinary.com/demo/image/upload/v1234/test.jpg';
    final optimized = CloudinaryService.getOptimizedUrl(
      url,
      width: 200,
      height: 200,
      quality: 80,
    );
    
    expect(optimized, contains('w_200'));
    expect(optimized, contains('h_200'));
    expect(optimized, contains('q_80'));
  });
}
```

## Support

For Cloudinary API documentation, visit: https://cloudinary.com/documentation

For Flutter file picker issues, check: https://pub.dev/packages/file_selector
