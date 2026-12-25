import 'dart:io';

import 'package:flutter/material.dart';
import 'package:file_picker/file_picker.dart';

import '../../models/crop_details_model.dart';
import '../../models/crop_image_model.dart';
import '../../services/crop_service.dart';

import '../widgets/crop_form_helpers.dart';

Future<void> openCropImage({
  required BuildContext context,
  required CropService service,
  required int imageId,
}) async {

  final bytes = await service.viewImage(
    imageId: imageId,
  );

  if (!context.mounted) return;

  await showDialog<void>(
    context: context,

    builder: (context) {
      return Dialog(
        backgroundColor: Colors.black,

        child: Column(
          mainAxisSize: MainAxisSize.min,

          children: [
            Align(
              alignment: Alignment.centerRight,

              child: IconButton(
                onPressed: () => Navigator.pop(context),

                icon: const Icon(
                  Icons.close,
                  color: Colors.white,
                ),
              ),
            ),

            Flexible(
              child: InteractiveViewer(
                minScale: 0.5,
                maxScale: 5,

                child: Image.memory(
                  bytes,
                  fit: BoxFit.contain,
                ),
              ),
            ),
          ],
        ),
      );
    },
  );
}

class CropImagesStep extends StatefulWidget {
  final CropDetailsModel details;

  final CropService service;

  final Future<void> Function() onChanged;

  final VoidCallback onContinue;

  final ValueChanged<bool> onBusyChanged;

  const CropImagesStep({
    super.key,
    required this.details,
    required this.service,
    required this.onChanged,
    required this.onContinue,
    required this.onBusyChanged,
  });

  @override
  State<CropImagesStep> createState() =>
      _CropImagesStepState();
}

class _CropImagesStepState
    extends State<CropImagesStep> {

  bool _isBusy = false;

  static const int _maxImages = 5;

  static const int _maxImageSize =
      5 * 1024 * 1024;

  static const int _maxTotalSize =
      25 * 1024 * 1024;

  Future<void> _run(
    Future<void> Function() operation,
  ) async {

    if (_isBusy) return;

    setState(() => _isBusy = true);

    widget.onBusyChanged(true);

    try {
      await operation();

    } catch (e) {
      if (!mounted) return;

      showCropMessage(
        context,
        e.toString(),
        isError: true,
      );

    } finally {
      if (mounted) {
        setState(() => _isBusy = false);

        widget.onBusyChanged(false);
      }
    }
  }

  Future<void> _uploadImage() async {
    if (!widget.details.isEditable) return;

    if (widget.details.totalImages >= _maxImages) {
      showCropMessage(
        context,
        'Maximum five photographs allowed',
        isError: true,
      );

      return;
    }

    await _run(() async {

      final files = await FilePicker.pickFiles(
        type: FileType.custom,

        allowedExtensions: [
          'jpg',
          'jpeg',
          'png',
        ],
      );

      if (files == null || files.isEmpty) {
        return;
      }

      if (files.length != 1) {
        throw Exception(
          'Select one photograph at a time',
        );
      }

      final file = files.first;

      final path = file.path;

      if (path == null) {
        throw Exception(
          'Unable to access selected photograph',
        );
      }

      final extension = file.extension?.toLowerCase();

      if (!['jpg', 'jpeg', 'png'].contains(extension)) {
        throw Exception(
          'Only JPG and PNG photographs are allowed',
        );
      }

      final size = await File(path).length();

      if (size <= 0 || size > _maxImageSize) {
        throw Exception(
          'Photograph must be between 1 byte and 5 MB',
        );
      }

      if (widget.details.totalImageSize + size >
          _maxTotalSize) {
        throw Exception(
          'Total photograph size cannot exceed 25 MB',
        );
      }

      await widget.service.uploadImage(
        cropId: widget.details.crop.id,

        filePath: path,

        fileName: file.name,
      );

      await widget.onChanged();

      if (!mounted) return;

      showCropMessage(
        context,
        'Photograph uploaded successfully',
      );
    });
  }

  Future<void> _viewImage(
    CropImageModel image,
  ) async {

    await _run(() async {
      await openCropImage(
        context: context,
        service: widget.service,
        imageId: image.id,
      );
    });
  }

  Future<void> _deleteImage(
    CropImageModel image,
  ) async {

    if (_isBusy ||
        !widget.details.isEditable) {
      return;
    }

    final confirmed = await showDialog<bool>(
      context: context,

      builder: (context) {
        return AlertDialog(
          title: const Text('Delete Photograph'),

          content: Text(
            'Remove ${image.originalName}?',
          ),

          actions: [
            TextButton(
              onPressed: () =>
                  Navigator.pop(context, false),

              child: const Text('Cancel'),
            ),

            TextButton(
              onPressed: () =>
                  Navigator.pop(context, true),

              child: const Text(
                'Delete',

                style: TextStyle(
                  color: Colors.red,
                ),
              ),
            ),
          ],
        );
      },
    );

    if (confirmed != true || !mounted) return;

    await _run(() async {

      await widget.service.deleteImage(
        imageId: image.id,
      );

      await widget.onChanged();

      if (!mounted) return;

      showCropMessage(
        context,
        'Photograph deleted',
      );
    });
  }

  Widget _imageTile(CropImageModel image) {
    final isCover =
        widget.details.coverImage?.id == image.id;

    return Card(
      color: Colors.white,
      elevation: 0,

      margin: const EdgeInsets.only(bottom: 12),

      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(14),

        side: BorderSide(
          color: Colors.grey.shade200,
        ),
      ),

      child: Padding(
        padding: const EdgeInsets.all(12),

        child: Row(
          children: [
            Container(
              width: 50,
              height: 50,

              decoration: BoxDecoration(
                color: cropPrimaryColor.withValues(
                  alpha: 0.08,
                ),

                borderRadius:
                    BorderRadius.circular(10),
              ),

              child: const Icon(
                Icons.image_outlined,
                color: cropPrimaryColor,
              ),
            ),

            const SizedBox(width: 10),

            Expanded(
              child: Column(
                crossAxisAlignment:
                    CrossAxisAlignment.start,

                children: [
                  Text(
                    image.originalName,

                    maxLines: 2,

                    overflow: TextOverflow.ellipsis,

                    style: const TextStyle(
                      fontWeight: FontWeight.w600,
                    ),
                  ),

                  Text(
                    image.formattedSize,

                    style: const TextStyle(
                      color: Colors.grey,
                      fontSize: 12,
                    ),
                  ),

                  if (isCover)
                    const Text(
                      'Cover photograph',

                      style: TextStyle(
                        color: cropPrimaryColor,
                        fontSize: 11,
                      ),
                    ),
                ],
              ),
            ),

            IconButton(
              onPressed: _isBusy
                  ? null
                  : () => _viewImage(image),

              icon: const Icon(
                Icons.visibility_outlined,
                color: cropPrimaryColor,
              ),
            ),

            if (widget.details.isEditable)
              IconButton(
                onPressed: _isBusy
                    ? null
                    : () => _deleteImage(image),

                icon: const Icon(
                  Icons.delete_outline,
                  color: Colors.red,
                ),
              ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {

    final details = widget.details;

    final canUpload =
        !_isBusy &&
        details.isEditable &&
        details.totalImages < _maxImages;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,

      children: [
        const Text(
          'Crop Photographs',

          style: TextStyle(
            color: cropPrimaryColor,
            fontSize: 23,
            fontWeight: FontWeight.bold,
          ),
        ),

        const SizedBox(height: 8),

        const Text(
          'Upload photographs of the crop or prepared '
          'cultivation field. At least one is required.',
        ),

        const SizedBox(height: 24),

        Row(
          children: [
            const Text(
              'Uploaded Photographs',

              style: TextStyle(
                fontWeight: FontWeight.w600,
              ),
            ),

            const Spacer(),

            Text(
              '${details.totalImages}/$_maxImages',
            ),
          ],
        ),

        const SizedBox(height: 10),

        LinearProgressIndicator(
          value: (details.totalImages / _maxImages)
              .clamp(0.0, 1.0)
              .toDouble(),

          color: cropPrimaryColor,

          backgroundColor: Colors.grey.shade200,

          minHeight: 7,
        ),

        const SizedBox(height: 18),

        ...details.images.map(_imageTile),

        if (details.images.isEmpty)
          const Padding(
            padding: EdgeInsets.all(20),

            child: Center(
              child: Text(
                'No photographs uploaded yet',
              ),
            ),
          ),

        if (details.isEditable)
          SizedBox(
            width: double.infinity,

            child: OutlinedButton(
              onPressed: canUpload
                  ? _uploadImage
                  : null,

              style: OutlinedButton.styleFrom(
                foregroundColor: cropPrimaryColor,

                padding: const EdgeInsets.all(24),

                side: const BorderSide(
                  color: cropPrimaryColor,
                ),
              ),

              child: const Column(
                children: [
                  Icon(
                    Icons.cloud_upload_outlined,
                    size: 36,
                  ),

                  SizedBox(height: 8),

                  Text('Upload Crop Photograph'),

                  SizedBox(height: 4),

                  Text(
                    'JPG or PNG · Maximum 5 MB',

                    style: TextStyle(fontSize: 12),
                  ),
                ],
              ),
            ),
          ),

        if (_isBusy) ...[
          const SizedBox(height: 16),
          const LinearProgressIndicator(),
        ],

        const SizedBox(height: 24),

        SizedBox(
          width: double.infinity,

          child: FilledButton(
            onPressed:
                _isBusy ||
                !details.hasImages ||
                !details.isEditable
                    ? null
                    : widget.onContinue,

            style: FilledButton.styleFrom(
              backgroundColor: cropPrimaryColor,

              padding: const EdgeInsets.symmetric(
                vertical: 16,
              ),
            ),

            child: const Text(
              'Continue to Share Configuration',
            ),
          ),
        ),
      ],
    );
  }
}