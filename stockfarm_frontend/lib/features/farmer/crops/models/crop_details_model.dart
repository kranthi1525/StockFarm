import 'crop_model.dart';
import 'crop_image_model.dart';
import 'crop_listing_model.dart';

class CropDetailsModel {
  final CropModel crop;

  final CropListingModel? listing;

  final List<CropImageModel> images;

  final bool isEditable;

  // Total number of cultivation updates
  final int totalUpdates;

  const CropDetailsModel({
    required this.crop,
    required this.listing,
    required this.images,
    required this.isEditable,
    this.totalUpdates = 0,
  });

  factory CropDetailsModel.fromJson(
    Map<String, dynamic> json,
  ) {
    final listingJson = json['listing'];

    final cropJson = Map<String, dynamic>.from(
      json['crop'],
    );

    // Listing status may be returned separately.

    if (listingJson is Map) {
      cropJson['verification_status'] =
          listingJson['verification_status'];

      cropJson['listing_status'] =
          listingJson['listing_status'];
    }

    return CropDetailsModel(
      crop: CropModel.fromJson(cropJson),

      listing: listingJson == null
          ? null
          : CropListingModel.fromJson(
              Map<String, dynamic>.from(
                listingJson,
              ),
            ),

      images: (json['images'] as List? ?? [])
          .map(
            (image) => CropImageModel.fromJson(
              Map<String, dynamic>.from(image),
            ),
          )
          .toList(),

      isEditable: json['is_editable'] == true ||
          json['is_editable'].toString() == '1',

      // Parse cultivation update count
      totalUpdates:
          int.tryParse(
            json['total_updates'].toString(),
          ) ?? 0,
    );
  }

  // --------------------------------
  // Image and listing getters
  // --------------------------------

  bool get hasImages => images.isNotEmpty;

  bool get hasListing => listing != null;

  int get totalImages => images.length;

  int get totalImageSize => images.fold(
        0,
        (total, image) => total + image.fileSize,
      );

  // Check whether cultivation updates exist

  bool get hasUpdates => totalUpdates > 0;

  // --------------------------------
  // Cover image
  // --------------------------------

  CropImageModel? get coverImage {
    if (images.isEmpty) return null;

    final sorted = [...images];

    sorted.sort((a, b) {
      final order =
          a.displayOrder.compareTo(b.displayOrder);

      return order == 0
          ? a.id.compareTo(b.id)
          : order;
    });

    return sorted.first;
  }

  // --------------------------------
  // Submission requirements
  // --------------------------------

  List<String> get missingRequirements {
    final missing = <String>[];

    if (!hasImages) {
      missing.add('Upload at least one crop image');
    }

    if (!hasListing) {
      missing.add('Complete share configuration');
    }

    if (listing?.isDeadlineExpired == true) {
      missing.add('Update the purchase deadline');
    }

    return missing;
  }

  // --------------------------------
  // Management permissions
  // --------------------------------

  bool get canSubmit =>
      isEditable && missingRequirements.isEmpty;

  bool get canPause =>
      crop.isActive &&
      listing?.canPause == true;

  bool get canResume =>
      crop.isActive &&
      (crop.isPlanned || crop.isCultivating) &&
      listing?.canResume == true;
}