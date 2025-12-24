import 'package:flutter/material.dart';
import 'package:talent/core/services/image_picker_service.dart';

/// Widget for uploading and displaying business logo
class BusinessLogoUploadWidget extends StatefulWidget {
  const BusinessLogoUploadWidget({
    super.key,
    required this.businessId,
    required this.onImageUploaded,
    this.initialImageUrl,
  });

  final String businessId;
  final ValueChanged<String> onImageUploaded;
  final String? initialImageUrl;

  @override
  State<BusinessLogoUploadWidget> createState() =>
      _BusinessLogoUploadWidgetState();
}

class _BusinessLogoUploadWidgetState extends State<BusinessLogoUploadWidget> {
  String? _currentImageUrl;
  bool _isUploading = false;

  @override
  void initState() {
    super.initState();
    _currentImageUrl = widget.initialImageUrl;
  }

  Future<void> _pickAndUploadLogo() async {
    setState(() => _isUploading = true);

    try {
      final uploadedUrl = await ImagePickerService.pickAndUploadBusinessLogo(
        businessId: widget.businessId,
        title: 'Select Business Logo',
      );

      if (uploadedUrl != null && mounted) {
        setState(() => _currentImageUrl = uploadedUrl);
        widget.onImageUploaded(uploadedUrl);

        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Logo uploaded successfully'),
              duration: Duration(seconds: 2),
            ),
          );
        }
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error uploading logo: $e'),
            duration: const Duration(seconds: 3),
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _isUploading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        // Logo Display Area
        Container(
          width: 150,
          height: 150,
          decoration: BoxDecoration(
            border: Border.all(
              color: Colors.grey.shade300,
              width: 2,
            ),
            borderRadius: BorderRadius.circular(12),
            color: Colors.grey.shade100,
          ),
          child: _currentImageUrl != null
              ? ClipRRect(
                  borderRadius: BorderRadius.circular(10),
                  child: Image.network(
                    _currentImageUrl!,
                    fit: BoxFit.cover,
                    errorBuilder: (context, error, stackTrace) {
                      return Center(
                        child: Icon(
                          Icons.image_not_supported,
                          color: Colors.grey.shade400,
                          size: 50,
                        ),
                      );
                    },
                    loadingBuilder: (context, child, loadingProgress) {
                      if (loadingProgress == null) return child;
                      return Center(
                        child: CircularProgressIndicator(
                          value: loadingProgress.expectedTotalBytes != null
                              ? loadingProgress.cumulativeBytesLoaded /
                                  loadingProgress.expectedTotalBytes!
                              : null,
                        ),
                      );
                    },
                  ),
                )
              : Center(
                  child: Icon(
                    Icons.business,
                    size: 50,
                    color: Colors.grey.shade400,
                  ),
                ),
        ),
        const SizedBox(height: 16),
        // Upload Button
        FilledButton.icon(
          onPressed: _isUploading ? null : _pickAndUploadLogo,
          icon: _isUploading
              ? const SizedBox(
                  width: 20,
                  height: 20,
                  child: CircularProgressIndicator(strokeWidth: 2),
                )
              : const Icon(Icons.cloud_upload),
          label: Text(_isUploading ? 'Uploading...' : 'Upload Logo'),
        ),
        if (_currentImageUrl != null) ...[
          const SizedBox(height: 8),
          TextButton(
            onPressed: _isUploading
                ? null
                : () {
                    setState(() => _currentImageUrl = null);
                    widget.onImageUploaded('');
                  },
            child: const Text('Remove Logo'),
          ),
        ],
      ],
    );
  }
}
