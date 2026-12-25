class FarmDocumentModel {

  final int id;

  final int farmId;

  final String documentType;

  final String originalName;

  final String mimeType;

  final int fileSize;

  final String? uploadedAt;


  const FarmDocumentModel({
    required this.id,
    required this.farmId,
    required this.documentType,
    required this.originalName,
    required this.mimeType,
    required this.fileSize,
    this.uploadedAt,
  });

  factory FarmDocumentModel.fromJson(
    Map<String, dynamic> json,
  ){

    return FarmDocumentModel(

      
      id: int.parse(
        json['id'].toString(),
      ),

      farmId: int.parse(
        json['farm_id'].toString(),
      ),

      documentType:
          json['document_type'] as String,

      originalName:
          json['original_name'] as String,

      mimeType:
          json['mime_type'] as String,

      fileSize: int.parse(
        json['file_size'].toString(),
      ),

      uploadedAt:
          json['uploaded_at']?.toString(),
    );
  }

  bool get isImage => mimeType.startsWith('image/');

  bool get isPdf => mimeType == 'application/pdf';

  String get formattedSize {

    if(fileSize >= 1024 * 1024) {

      return '${(fileSize/(1024 * 1024)).toStringAsFixed(2)} MB';

    }

    return '${(fileSize / 1024).toStringAsFixed(1)} KB';
  }

  String get documentTitle {

    switch (documentType) {

      case 'farm_photo':
        return 'Farm Photograph';

      case 'land_ownership_proof':
        return 'Land Ownership Proof';

      case 'cultivation_proof':
        return 'Cultivation Proof';

      case 'lease_agreement':
        return 'Lease Agreement';

      default:
        return 'Other Document';
    }
  }
}