# Cloudinary Integration Architecture

## System Architecture Diagram

```
┌─────────────────────────────────────────────────────────────────┐
│                    Flutter App UI Layer                          │
├─────────────────────────────────────────────────────────────────┤
│                                                                   │
│  ┌──────────────────────┐  ┌───────────────────┐  ┌────────────┐│
│  │ BusinessLogoUpload   │  │ WorkerProfileImage│  │ Portfolio  ││
│  │ Widget               │  │ UploadWidget      │  │ Upload     ││
│  │                      │  │                   │  │ Widget     ││
│  │ • Pick image         │  │ • Circular display│  │ • Gallery  ││
│  │ • Show upload        │  │ • Camera overlay  │  │ • Multiple ││
│  │ • Error handling     │  │ • Auto crop       │  │ • Remove   ││
│  └──────────┬───────────┘  └────────┬──────────┘  └──────┬─────┘│
│             │                       │                    │       │
└─────────────┼───────────────────────┼────────────────────┼───────┘
              │                       │                    │
┌─────────────┼───────────────────────┼────────────────────┼───────┐
│ Service Layer                       │                    │       │
│             ▼                       ▼                    ▼       │
│  ┌──────────────────────────────────────────────────────────────┐│
│  │         ImagePickerService                                   ││
│  │  • pickAndUploadBusinessLogo()                               ││
│  │  • pickAndUploadWorkerProfileImage()                         ││
│  │  • pickAndUploadPortfolioImage()                             ││
│  │  • pickAndUploadMultiplePortfolioImages()                    ││
│  │  • validateImageFile()                                       ││
│  └────────────────┬─────────────────────────────────────────────┘│
│                   │                                               │
│                   ▼                                               │
│  ┌──────────────────────────────────────────────────────────────┐│
│  │         CloudinaryService                                    ││
│  │  • uploadImage() - Generic upload                            ││
│  │  • uploadBusinessLogo() - 1:1 aspect ratio                   ││
│  │  • uploadWorkerProfileImage() - Face gravity                 ││
│  │  • uploadPortfolioImage() - Auto compression                 ││
│  │  • getOptimizedUrl() - Custom transformations                ││
│  │  • getThumbnailUrl() - Size: 200px                           ││
│  │  • getPreviewUrl() - Size: 500px                             ││
│  └────────────────┬─────────────────────────────────────────────┘│
│                   │                                               │
└───────────────────┼───────────────────────────────────────────────┘
                    │
                    │ HTTP MultipartRequest
                    │
┌───────────────────┴───────────────────────────────────────────────┐
│              Cloudinary Cloud Storage                              │
├───────────────────────────────────────────────────────────────────┤
│                                                                    │
│  ┌────────────────────┐  ┌──────────────────┐  ┌──────────────┐ │
│  │ business_logos/    │  │ worker_profiles/ │  │ worker_      │ │
│  │ {businessId}/      │  │ {workerId}/      │  │ portfolio/   │ │
│  │ └── logo (1)       │  │ └── profile_     │  │ {workerId}/  │ │
│  │                    │  │     picture (1)  │  │ └── portfolio│ │
│  │ Transformations:   │  │                  │  │     _{ts}(n) │ │
│  │ • 1:1 aspect ratio │  │ Transformations: │  │              │ │
│  │ • Square crop      │  │ • Face gravity   │  │ Optimization:│ │
│  │                    │  │ • 1:1 ratio      │  │ • Auto crop  │ │
│  └────────────────────┘  └──────────────────┘  │ • Compress   │ │
│                                                 └──────────────┘ │
│                                                                  │
│  All images: WebP format, configurable quality, auto-scaled    │
└──────────────────────────────────────────────────────────────────┘
```

## Data Flow Diagram

```
User Action (Pick Image)
        │
        ▼
┌──────────────────────┐
│ User selects image   │
│ from device          │
└──────────────────────┘
        │
        ▼
┌──────────────────────────────────┐
│ ImagePickerService               │
│ Validates file:                  │
│ • Size < 10MB                    │
│ • Format supported               │
└──────────────────────────────────┘
        │
        ├─ Invalid ───► Show error
        │
        └─ Valid
           │
           ▼
┌──────────────────────────────────┐
│ CloudinaryService                │
│ Creates MultipartRequest with:   │
│ • File data                      │
│ • Upload preset (unsigned)       │
│ • Folder path                    │
│ • Transformation params          │
└──────────────────────────────────┘
        │
        ▼
┌──────────────────────────────────┐
│ Send to Cloudinary API           │
│ POST /v1_1/{cloudName}/upload    │
└──────────────────────────────────┘
        │
        ├─ Error ───► Show error message
        │
        └─ Success (200)
           │
           ▼
┌──────────────────────────────────┐
│ Receive response:                │
│ {                                │
│   "secure_url": "https://...",   │
│   "public_id": "...",            │
│   "width": 100,                  │
│   "height": 100,                 │
│   ...                            │
│ }                                │
└──────────────────────────────────┘
        │
        ▼
┌──────────────────────────────────┐
│ Widget updates UI:               │
│ • Display uploaded image         │
│ • Show success message           │
│ • Emit onImageUploaded callback  │
└──────────────────────────────────┘
        │
        ▼
┌──────────────────────────────────┐
│ App saves to backend:            │
│ PUT /api/business/{id}/logo      │
│ Body: { "logoUrl": "https://..." │
└──────────────────────────────────┘
        │
        ▼
┌──────────────────────────────────┐
│ Image displayed with             │
│ optimizations:                   │
│ getThumbnailUrl() for lists      │
│ getPreviewUrl() for details      │
└──────────────────────────────────┘
```

## Component Interaction Diagram

```
┌─ UI Layer ─────────────────────────────────────────┐
│                                                     │
│  BusinessLogoUploadWidget                          │
│  ├─ state: _currentImageUrl                        │
│  ├─ state: _isUploading                            │
│  └─ method: _pickAndUploadLogo()                   │
│      │                                              │
│      └──► ImagePickerService.                      │
│           pickAndUploadBusinessLogo()              │
│               │                                     │
└────────────────┼─────────────────────────────────┘
                 │
┌────────────────┴─────────────────────────────────┐
│ Service Layer                                    │
│                                                  │
│  ImagePickerService                             │
│  ├─ _pickImageFile()                            │
│  ├─ validate file                               │
│  └─ CloudinaryService.uploadBusinessLogo()      │
│      │                                           │
│      └──► CloudinaryService                     │
│          ├─ uploadImage()                       │
│          ├─ create MultipartRequest             │
│          ├─ add file + params                   │
│          └─ send to API                         │
│              │                                  │
└──────────────┼──────────────────────────────────┘
               │
┌──────────────┴──────────────────────────────────┐
│ External Services                              │
│                                                 │
│  Device File System (file_selector)            │
│  Cloudinary Cloud API                          │
│  Network Layer (HTTP)                          │
│                                                 │
└────────────────────────────────────────────────┘
```

## Folder Structure in Cloudinary

```
Cloudinary Cloud Storage
│
├── business_logos/                           (Business logos folder)
│   ├── business-001/
│   │   └── logo                              (Latest logo for business-001)
│   │       ├── versions (auto-managed)
│   │       └── metadata
│   │
│   ├── business-002/
│   │   └── logo
│   │
│   └── ... (more businesses)
│
├── worker_profiles/                          (Worker profile pictures)
│   ├── worker-001/
│   │   └── profile_picture                   (Latest profile pic)
│   │       ├── versions (face-focused)
│   │       └── metadata
│   │
│   ├── worker-002/
│   │   └── profile_picture
│   │
│   └── ... (more workers)
│
└── worker_portfolio/                         (Worker portfolio images)
    ├── worker-001/
    │   ├── portfolio_1702000000000           (Timestamp-based)
    │   ├── portfolio_1702000001000
    │   ├── portfolio_1702000002000
    │   └── ... (multiple portfolio items)
    │
    ├── worker-002/
    │   ├── portfolio_1702000010000
    │   └── ... (multiple portfolio items)
    │
    └── ... (more workers)
```

## Image Transformation Pipeline

```
Original Image (from device)
        │
        ▼
┌──────────────────────────────┐
│ Validation                   │
│ • Check file size < 10MB     │
│ • Check format (jpg/png...)  │
│ • Verify readable            │
└──────────────────────────────┘
        │
        ▼
┌──────────────────────────────┐
│ Cloudinary Upload            │
│ • Multipart form data        │
│ • Set folder path            │
│ • Set public_id              │
│ • Request transformations    │
└──────────────────────────────┘
        │
        ▼
┌──────────────────────────────┐
│ Cloudinary Processing        │
│ • Store original             │
│ • Apply requested transforms │
│   (aspect ratio, crop, etc)  │
│ • Generate derivatives       │
└──────────────────────────────┘
        │
        ▼
┌──────────────────────────────┐
│ Response URLs                │
│ • secure_url (HTTPS)         │
│ • public_id                  │
│ • version info               │
│ • metadata                   │
└──────────────────────────────┘
        │
        ├─ Save to Database
        │
        ├─ Thumbnail (80px)
        │  └─ getThumbnailUrl()
        │     Quality: 75, Format: WebP
        │
        ├─ Preview (300px)
        │  └─ getPreviewUrl()
        │     Quality: 80, Format: WebP
        │
        └─ Full (Original)
           └─ Direct URL
              Original transformations applied
```

## Supported Image Transformations

```
Business Logo Transform:
  aspect_ratio: 1:1
  crop: fill
  gravity: center
  quality: 80
  format: webp
  
Worker Profile Transform:
  aspect_ratio: 1:1
  crop: fill
  gravity: face
  quality: 85
  format: webp
  
Portfolio Transform:
  quality: 80
  format: webp
  auto-compression: true
```

---

This architecture ensures:
✅ Separation of concerns (UI, Services, API)
✅ Reusability (widgets + services)
✅ Scalability (folder structure handles growth)
✅ Optimization (URL transformations)
✅ Error handling (validation + feedback)
✅ Security (unsigned uploads, validation)
