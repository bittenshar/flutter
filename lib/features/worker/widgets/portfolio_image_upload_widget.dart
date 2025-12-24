import 'package:flutter/material.dart';
import 'package:talent/core/services/image_picker_service.dart';

/// Widget for uploading and managing portfolio images
class PortfolioImageUploadWidget extends StatefulWidget {
  const PortfolioImageUploadWidget({
    super.key,
    required this.workerId,
    required this.onImagesUploaded,
    this.initialImageUrls = const [],
    this.maxImages = 10,
  });

  final String workerId;
  final ValueChanged<List<String>> onImagesUploaded;
  final List<String> initialImageUrls;
  final int maxImages;

  @override
  State<PortfolioImageUploadWidget> createState() =>
      _PortfolioImageUploadWidgetState();
}

class _PortfolioImageUploadWidgetState
    extends State<PortfolioImageUploadWidget> {
  late List<String> _imageUrls;
  bool _isUploading = false;

  @override
  void initState() {
    super.initState();
    _imageUrls = List.from(widget.initialImageUrls);
  }

  Future<void> _pickAndUploadImages() async {
    final remainingSlots = widget.maxImages - _imageUrls.length;

    if (remainingSlots <= 0) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
                'Maximum ${widget.maxImages} images allowed. Remove some images first.'),
          ),
        );
      }
      return;
    }

    setState(() => _isUploading = true);

    try {
      final uploadedUrls =
          await ImagePickerService.pickAndUploadMultiplePortfolioImages(
        workerId: widget.workerId,
        title: 'Select Portfolio Images',
      );

      if (uploadedUrls.isNotEmpty && mounted) {
        setState(() {
          _imageUrls.addAll(uploadedUrls.take(remainingSlots));
        });
        widget.onImagesUploaded(_imageUrls);

        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(
                  '${uploadedUrls.length} image${uploadedUrls.length > 1 ? 's' : ''} uploaded successfully'),
              duration: const Duration(seconds: 2),
            ),
          );
        }
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error uploading images: $e'),
            duration: const Duration(seconds: 3),
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _isUploading = false);
    }
  }

  void _removeImage(int index) {
    setState(() {
      _imageUrls.removeAt(index);
    });
    widget.onImagesUploaded(_imageUrls);

    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Image removed'),
        duration: Duration(seconds: 1),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        // Header with count
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              'Portfolio Images',
              style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
            ),
            Text(
              '${_imageUrls.length}/${widget.maxImages}',
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: Colors.grey,
                  ),
            ),
          ],
        ),
        const SizedBox(height: 12),

        // Upload button
        FilledButton.icon(
          onPressed: _isUploading ? null : _pickAndUploadImages,
          icon: _isUploading
              ? const SizedBox(
                  width: 20,
                  height: 20,
                  child: CircularProgressIndicator(strokeWidth: 2),
                )
              : const Icon(Icons.add_photo_alternate),
          label: Text(
            _isUploading ? 'Uploading...' : 'Add Images',
          ),
        ),
        const SizedBox(height: 16),

        // Images grid
        if (_imageUrls.isNotEmpty)
          GridView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 3,
              mainAxisSpacing: 8,
              crossAxisSpacing: 8,
            ),
            itemCount: _imageUrls.length,
            itemBuilder: (context, index) {
              return _PortfolioImageTile(
                imageUrl: _imageUrls[index],
                onRemove: () => _removeImage(index),
              );
            },
          )
        else
          Center(
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 32),
              child: Text(
                'No portfolio images yet',
                style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                      color: Colors.grey,
                    ),
              ),
            ),
          ),
      ],
    );
  }
}

/// Individual portfolio image tile with remove button
class _PortfolioImageTile extends StatelessWidget {
  const _PortfolioImageTile({
    required this.imageUrl,
    required this.onRemove,
  });

  final String imageUrl;
  final VoidCallback onRemove;

  @override
  Widget build(BuildContext context) {
    return Stack(
      fit: StackFit.expand,
      children: [
        // Image
        Container(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(8),
            color: Colors.grey.shade200,
          ),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(8),
            child: Image.network(
              imageUrl,
              fit: BoxFit.cover,
              errorBuilder: (context, error, stackTrace) {
                return Center(
                  child: Icon(
                    Icons.image_not_supported,
                    color: Colors.grey.shade400,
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
          ),
        ),
        // Remove button
        Positioned(
          top: 4,
          right: 4,
          child: GestureDetector(
            onTap: onRemove,
            child: Container(
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                // ignore: deprecated_member_use
                color: Colors.red.withOpacity(0.8),
                boxShadow: [
                  BoxShadow(
                    // ignore: deprecated_member_use
                    color: Colors.black.withOpacity(0.2),
                    blurRadius: 2,
                  ),
                ],
              ),
              padding: const EdgeInsets.all(4),
              child: const Icon(
                Icons.close,
                color: Colors.white,
                size: 16,
              ),
            ),
          ),
        ),
      ],
    );
  }
}
