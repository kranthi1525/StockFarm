import 'dart:io';

import 'package:flutter/material.dart';
import 'package:file_picker/file_picker.dart';
import 'package:path_provider/path_provider.dart';
import 'package:open_filex/open_filex.dart';

import '../../models/farm_details_model.dart';
import '../../models/farm_document_model.dart';
import '../../services/farm_service.dart';


// Reusable document viewer

Future<void> openFarmDocument({
  required BuildContext context,
  required FarmDocumentModel document,
  required FarmService service,
}) async {
  final bytes = await service.viewDocument(
    documentId: document.id,
  );

  if (!context.mounted) return;

  if (document.isImage) {
    await showDialog<void>(
      context: context,
      builder: (context) {
        return Dialog(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Row(
                children: [
                  const Spacer(),
                  IconButton(
                    onPressed: () =>
                        Navigator.pop(context),
                    icon: const Icon(Icons.close),
                  ),
                ],
              ),
              Flexible(
                child: InteractiveViewer(
                  child: Image.memory(bytes),
                ),
              ),
            ],
          ),
        );
      },
    );

  } else if (document.isPdf) {
    final directory = await getTemporaryDirectory();

    final file = File(
      '${directory.path}/farm_${document.id}.pdf',
    );

    await file.writeAsBytes(bytes, flush: true);

    final result = await OpenFilex.open(file.path);

    if (result.type != ResultType.done) {
      throw Exception(result.message);
    }
  } else {
    throw Exception('Unsupported document type');
  }
}


class FarmDocumentsStep extends StatefulWidget {
  final FarmDetailsModel details;
  final FarmService service;
  final Future<void> Function() onChanged;
  final VoidCallback onContinue;
  final ValueChanged<bool> onBusyChanged;

  const FarmDocumentsStep({
    super.key,
    required this.details,
    required this.service,
    required this.onChanged,
    required this.onContinue,
    required this.onBusyChanged,
  });

  @override
  State<FarmDocumentsStep> createState() =>
      _FarmDocumentsStepState();
}

class _FarmDocumentsStepState
    extends State<FarmDocumentsStep> {

  static const green = Color(0xFF214D35);

  bool _busy = false;

  static const documentTypes = {
    'farm_photo': 'Farm Photograph',
    'land_ownership_proof': 'Land Ownership Proof',
    'cultivation_proof': 'Cultivation Proof',
    'lease_agreement': 'Lease Agreement',
    'other': 'Other Documents',
  };

  void _message(String message) {
    if (!mounted) return;

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message)),
    );
  }

  Future<void> _run(
    Future<void> Function() action,
  ) async {
    if (_busy) return;

    setState(() => _busy = true);

    widget.onBusyChanged(true);

    try {
      await action();
    } catch (error) {
      _message(error.toString());
    } finally {
      if (mounted) {
        setState(() => _busy = false);
        widget.onBusyChanged(false);
      }
    }
  }

  Future<void> _upload(String type) async {
    await _run(() async {
      final isPhoto = type == 'farm_photo';

      final extensions = isPhoto
          ? ['jpg', 'jpeg', 'png']
          : ['jpg', 'jpeg', 'png', 'pdf'];

      final files = await FilePicker.pickFiles(
        type: FileType.custom,
        allowedExtensions: extensions,
      );

      if (files == null || files.isEmpty) return;

      if (files.length != 1) {
        throw Exception('Select one file at a time');
      }

      final file = files.first;

      final path = file.path;

      if (path == null) {
        throw Exception('Unable to access file');
      }

      final extension =
          file.extension?.toLowerCase();

      if (!extensions.contains(extension)) {
        throw Exception('Invalid file format');
      }

      final size = await File(path).length();

      final maxSize =
          (isPhoto ? 5 : 10) * 1024 * 1024;

      if (size <= 0 || size > maxSize) {
        throw Exception(
          'File must be within ${isPhoto ? 5 : 10} MB',
        );
      }

      if (widget.details.totalDocuments >= 15) {
        throw Exception(
          'Maximum 15 documents allowed',
        );
      }

      if (widget.details.totalDocumentsSize + size >
          50 * 1024 * 1024) {
        throw Exception(
          'Total document size cannot exceed 50 MB',
        );
      }

      await widget.service.uploadDocument(
        farmId: widget.details.farm.id,
        documentType: type,
        filePath: path,
        fileName: file.name,
      );

      await widget.onChanged();

      _message('Document uploaded successfully');
    });
  }

  Future<void> _view(
    FarmDocumentModel document,
  ) async {
    await _run(() async {
      await openFarmDocument(
        context: context,
        document: document,
        service: widget.service,
      );
    });
  }

  Future<void> _delete(
    FarmDocumentModel document,
  ) async {
    if (_busy) return;

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: const Text('Delete Document?'),
          content: Text(
            'Remove ${document.originalName}?',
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
              child: const Text('Delete'),
            ),
          ],
        );
      },
    );

    if (confirmed != true || !mounted) return;

    await _run(() async {
      await widget.service.deleteDocument(
        documentId: document.id,
      );

      await widget.onChanged();

      _message('Document deleted successfully');
    });
  }

  String _requirement(String type) {
    final ownership =
        widget.details.farm.ownershipType;

    switch (type) {
      case 'farm_photo':
        return 'Required · JPG/PNG · Max 5 MB';

      case 'land_ownership_proof':
        return ownership == 'mixed'
            ? 'Required · Max 10 MB'
            : 'Ownership or cultivation proof required';

      case 'cultivation_proof':
        return 'Supporting proof · Max 10 MB';

      case 'lease_agreement':
        return ownership == 'leased' ||
                ownership == 'mixed'
            ? 'Required · Max 10 MB'
            : 'Optional · Max 10 MB';

      default:
        return 'Optional · Max 10 MB';
    }
  }

  Widget _documentCard(
    String type,
    String title,
  ) {
    final documents =
        widget.details.getDocumentsByType(type);

    return Card(
      color: Colors.white,
      elevation: 0,
      margin: const EdgeInsets.only(bottom: 14),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              title,
              style: const TextStyle(
                fontWeight: FontWeight.bold,
                fontSize: 16,
                color: green,
              ),
            ),

            const SizedBox(height: 5),

            Text(
              _requirement(type),
              style: const TextStyle(fontSize: 12),
            ),

            const SizedBox(height: 10),

            ...documents.map((document) {
              return ListTile(
                contentPadding: EdgeInsets.zero,
                leading: const Icon(
                  Icons.check_circle,
                  color: green,
                ),
                title: Text(
                  document.originalName,
                  overflow: TextOverflow.ellipsis,
                ),
                subtitle: Text(
                  document.formattedSize,
                ),
                trailing: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    IconButton(
                      onPressed: _busy
                          ? null
                          : () => _view(document),
                      icon: const Icon(
                        Icons.visibility_outlined,
                      ),
                    ),
                    IconButton(
                      onPressed: _busy
                          ? null
                          : () => _delete(document),
                      icon: const Icon(
                        Icons.delete_outline,
                        color: Colors.red,
                      ),
                    ),
                  ],
                ),
              );
            }),

            SizedBox(
              width: double.infinity,
              child: OutlinedButton.icon(
                onPressed: _busy
                    ? null
                    : () => _upload(type),
                icon: const Icon(Icons.upload_file),
                label: Text(
                  documents.isEmpty
                      ? 'Choose File'
                      : 'Add Another File',
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final missing =
        widget.details.missingDocuments;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Farm Documents',
          style: TextStyle(
            fontSize: 23,
            fontWeight: FontWeight.bold,
            color: green,
          ),
        ),

        const SizedBox(height: 8),

        Text(
          '${widget.details.totalDocuments}/15 '
          'documents uploaded',
        ),

        const SizedBox(height: 16),

        if (_busy)
          const LinearProgressIndicator(),

        ...documentTypes.entries.map(
          (entry) => _documentCard(
            entry.key,
            entry.value,
          ),
        ),

        if (missing.isNotEmpty)
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: Colors.orange.shade50,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Column(
              crossAxisAlignment:
                  CrossAxisAlignment.start,
              children: [
                const Text(
                  'Missing Required Documents',
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 8),
                ...missing.map(
                  (item) => Text('• $item'),
                ),
              ],
            ),
          ),

        const SizedBox(height: 16),

        SizedBox(
          width: double.infinity,
          height: 50,
          child: ElevatedButton(
            onPressed:
                _busy || missing.isNotEmpty
                    ? null
                    : widget.onContinue,
            style: ElevatedButton.styleFrom(
              backgroundColor: green,
              foregroundColor: Colors.white,
            ),
            child: const Text(
              'Continue to Review',
            ),
          ),
        ),
      ],
    );
  }
}