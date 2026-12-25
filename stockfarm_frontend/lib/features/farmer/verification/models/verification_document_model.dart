class VerificationDocumentModel {

  final int id;
  final String documentType;
  final String originalName;
  final String mimeType;
  final int fileSize;
  final String? uploadedAt;

  const VerificationDocumentModel({
    required this.id,
    required this.documentType,
    required this.originalName,
    required this.mimeType,
    required this.fileSize,
    this.uploadedAt,
  });


  factory VerificationDocumentModel.fromJson(
    Map<String, dynamic> json,
  ){
    return VerificationDocumentModel(
            id: int.parse(json['id'].toString()), 
            documentType: json['document_type'] as String, 
            originalName: json['original_name'] as String, 
            mimeType: json['mime_type'] as String, 
            fileSize: int.parse(json['file_size'].toString()),
            uploadedAt: json['uploaded_at'] as String,
          );
  }

  bool get isImage => mimeType.startsWith('image/');

  bool get isPdf => mimeType == 'application/pdf';

  double get fileSizeInKB => fileSize / 1024;

  double get fileSizeInMB => fileSize/ (1024 * 1024);

  String get formattedFileSize{

     if (fileSize >= 1024 * 1024) {
      return '${fileSizeInMB.toStringAsFixed(2)} MB';
    }

    return '${fileSizeInKB.toStringAsFixed(2)} KB';
    
  }
}