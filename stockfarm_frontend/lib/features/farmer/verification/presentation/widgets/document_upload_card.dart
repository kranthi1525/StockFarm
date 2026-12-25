import 'package:flutter/material.dart';

import '../../models/document_requirement.dart';
import '../../models/verification_document_model.dart';

class DocumentUploadCard extends StatelessWidget {

  final DocumentRequirement requirement;

  final List<VerificationDocumentModel> documents;

  final VoidCallback? onUpload;

  final ValueChanged<VerificationDocumentModel>?
      onView;

  final ValueChanged<VerificationDocumentModel>?
      onDelete;

  final bool isUploading;

  const DocumentUploadCard({

    super.key,

    required this.requirement,

    required this.documents,

    required this.onUpload,

    required this.onView,

    required this.onDelete,

    this.isUploading = false,
  });

  String _formatFileSize(int bytes) {

    if (bytes >= 1024 * 1024) {

      return '${(bytes / (1024 * 1024))
          .toStringAsFixed(2)} MB';
    }

    return '${(bytes / 1024)
        .toStringAsFixed(1)} KB';
  }

  @override
  Widget build(BuildContext context) {

    final hasDocuments = documents.isNotEmpty;

    return Container(

      margin: const EdgeInsets.only(bottom: 16),

      padding: const EdgeInsets.all(16),

      decoration: BoxDecoration(

        color: Colors.white,

        borderRadius: BorderRadius.circular(16),

        border: Border.all(
          color: const Color(0xFFDCE5D9),
        ),
      ),

      child: Column(

        crossAxisAlignment: CrossAxisAlignment.start,

        children: [

          Row(

            crossAxisAlignment: CrossAxisAlignment.start,

            children: [

              Container(

                padding: const EdgeInsets.all(12),

                decoration: BoxDecoration(

                  color: const Color(0xFFE6EDE3),

                  borderRadius: BorderRadius.circular(12),
                ),

                child: const Icon(
                  Icons.description_outlined,
                  color: Color(0xFF214D35),
                ),
              ),

              const SizedBox(width: 12),

              Expanded(

                child: Column(

                  crossAxisAlignment:
                      CrossAxisAlignment.start,

                  children: [

                    Text(
                      requirement.title,

                      style: const TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 16,
                      ),
                    ),

                    const SizedBox(height: 4),

                    Text(
                      requirement.description,

                      style: const TextStyle(
                        fontSize: 12,
                        color: Colors.black54,
                      ),
                    ),

                    const SizedBox(height: 4),

                    Text(
                      requirement.isRequired
                          ? 'Required'
                          : 'Additional / alternative',

                      style: TextStyle(
                        fontSize: 12,
                        color: requirement.isRequired
                            ? Colors.red.shade700
                            : Colors.black54,
                      ),
                    ),
                  ],
                ),
              ),

              if (hasDocuments)

                const Icon(
                  Icons.check_circle,
                  color: Colors.green,
                ),
            ],
          ),

          const SizedBox(height: 14),

          Text(
            '${requirement.allowedExtensions.join(', ').toUpperCase()}'
            ' • Max ${requirement.maxSizeMB} MB per file',

            style: const TextStyle(
              fontSize: 12,
              color: Colors.black54,
            ),
          ),

          const SizedBox(height: 12),

          // Existing uploaded documents

          ...documents.map((document) {

            return Container(

              margin: const EdgeInsets.only(bottom: 8),

              decoration: BoxDecoration(
                color: const Color(0xFFF3F5F0),
                borderRadius: BorderRadius.circular(10),
              ),

              child: ListTile(

                contentPadding:
                    const EdgeInsets.symmetric(
                  horizontal: 10,
                ),

                leading: Icon(
                  document.mimeType.startsWith('image/')
                      ? Icons.image_outlined
                      : Icons.picture_as_pdf_outlined,
                  color: const Color(0xFF214D35),
                ),

                title: Text(
                  document.originalName,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(fontSize: 13),
                ),

                subtitle: Text(
                  _formatFileSize(document.fileSize),
                ),

                trailing: Row(

                  mainAxisSize: MainAxisSize.min,

                  children: [

                    IconButton(

                      tooltip: 'View document',

                      onPressed: onView == null
                          ? null
                          : () => onView!(document),

                      icon: const Icon(
                        Icons.visibility_outlined,
                        color: Color(0xFF214D35),
                      ),
                    ),

                    IconButton(

                      tooltip: 'Delete document',

                      onPressed: onDelete == null
                          ? null
                          : () => onDelete!(document),

                      icon: const Icon(
                        Icons.delete_outline,
                        color: Colors.red,
                      ),
                    ),
                  ],
                ),
              ),
            );
          }),

          SizedBox(

            width: double.infinity,

            child: OutlinedButton.icon(

              onPressed: onUpload,

              icon: isUploading

                  ? const SizedBox(
                      height: 18,
                      width: 18,

                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                      ),
                    )

                  : const Icon(
                      Icons.upload_file_outlined,
                    ),

              label: Text(
                isUploading
                    ? 'Uploading...'
                    : hasDocuments
                        ? 'Add Another File'
                        : 'Choose File',
              ),

              style: OutlinedButton.styleFrom(
                foregroundColor: const Color(0xFF214D35),
              ),
            ),
          ),
        ],
      ),
    );
  }
}