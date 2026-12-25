import 'package:flutter/foundation.dart';

class CropImageModel {

  final int id;
  final int cropId;
  final String originalName;
  final String mimeType;

  final int fileSize;
  final String? caption;

  final int displayOrder;
  final String? uploadedAt;

  const CropImageModel({
    required this.id,
    required this.cropId,
    required this.originalName,
    required this.mimeType,
    required this.fileSize,
    this.caption,
    required this.displayOrder,
    this.uploadedAt,
  });

  
  factory CropImageModel.fromJson(
    Map<String, dynamic> json,
  ){

    return CropImageModel(
      id: int.parse(json['id'].toString()),
      cropId: int.parse(json['crop_id'].toString(),),
      originalName: json['original_name'],
      mimeType: json['mime_type'],
      fileSize: int.parse(json['file_size'].toString(),),
      caption: json['caption'],
      displayOrder: int.parse((json['display_order'] ?? 0).toString(),),
      uploadedAt: json['uploaded_at'],
    );
  }

  String get formattedSize{
    if(fileSize >= 1024 * 1024){
      return '${(fileSize / (1024 * 1024 )).toStringAsFixed(2)} MB';
    }
    return '${(fileSize / 1024).toStringAsFixed(1)} KB';
  }
}
