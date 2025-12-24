// ignore_for_file: deprecated_member_use

import 'package:flutter/material.dart';
import 'package:talent/core/services/image_picker_service.dart';

/// Widget for uploading and displaying worker profile image
class WorkerProfileImageUploadWidget extends StatefulWidget {
  const WorkerProfileImageUploadWidget({
    super.key,
    required this.workerId,
    required this.onImageUploaded,
    this.initialImageUrl,
    this.size = 150,
  });

  final String workerId;
  final ValueChanged<String> onImageUploaded;
  final String? initialImageUrl;
  final double size;

  @override
  State<WorkerProfileImageUploadWidget> createState() =>
      _WorkerProfileImageUploadWidgetState();
}

class _WorkerProfileImageUploadWidgetState
    extends State<WorkerProfileImageUploadWidget> {
  String? _currentImageUrl;
  bool _isUploading = false;

  @override
  void initState() {
    super.initState();
    _currentImageUrl = widget.initialImageUrl;
  }

  Future<void> _pickAndUploadProfileImage() async {
    setState(() => _isUploading = true);

    try {
      final uploadedUrl =
          await ImagePickerService.pickAndUploadWorkerProfileImage(
        workerId: widget.workerId,
        title: 'Select Profile Picture',
      );

      if (uploadedUrl != null && mounted) {
        setState(() => _currentImageUrl = uploadedUrl);
        widget.onImageUploaded(uploadedUrl);

        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Profile picture updated successfully'),
              duration: Duration(seconds: 2),
            ),
          );
        }
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error uploading profile picture: $e'),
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
    return Stack(
      alignment: Alignment.center,
      children: [
        // Profile Image Circle
        Container(
          width: widget.size,
          height: widget.size,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            border: Border.all(
              color: Colors.grey.shade300,
              width: 2,
            ),
            color: Colors.grey.shade100,
          ),
          child: _currentImageUrl != null
              ? ClipOval(
                  child: Image.network(
                    _currentImageUrl!,
                    fit: BoxFit.cover,
                    errorBuilder: (context, error, stackTrace) {
                      return Center(
                        child: Icon(
                          Icons.person,
                          color: Colors.grey.shade400,
                          size: widget.size * 0.5,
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
                    Icons.person,
                    size: widget.size * 0.5,
                    color: Colors.grey.shade400,
                  ),
                ),
        ),
        // Upload Button Overlay
        Positioned(
          bottom: 0,
          right: 0,
          child: GestureDetector(
            onTap: _isUploading ? null : _pickAndUploadProfileImage,
            child: Container(
              width: widget.size * 0.35,
              height: widget.size * 0.35,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: Theme.of(context).primaryColor,
                border: Border.all(
                  color: Colors.white,
                  width: 2,
                ),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withOpacity(0.2),
                    blurRadius: 4,
                    offset: const Offset(0, 2),
                  ),
                ],
              ),
              child: _isUploading
                  ? const Center(
                      child: SizedBox(
                        width: 16,
                        height: 16,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          valueColor:
                              AlwaysStoppedAnimation<Color>(Colors.white),
                        ),
                      ),
                    )
                  : const Icon(
                      Icons.camera_alt,
                      color: Colors.white,
                      size: 20,
                    ),
            ),
          ),
        ),
      ],
    );
  }
}
