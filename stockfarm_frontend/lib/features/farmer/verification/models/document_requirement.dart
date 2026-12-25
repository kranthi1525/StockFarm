import 'verification_application_model.dart';

class DocumentRequirement {

  final String type;
  final String title;
  final String description;

  final bool isRequired;

  final int maxSizeMB;

  final List<String> allowedExtensions;

  const DocumentRequirement({

    required this.type,
    required this.title,
    required this.description,

    required this.isRequired,

    required this.maxSizeMB,

    required this.allowedExtensions,
  });

  int get maxSizeBytes =>
      maxSizeMB * 1024 * 1024;

  static List<DocumentRequirement> forApplication(
    VerificationApplicationModel application,
  ) {

    final requiresLease =
        application.landOwnershipType == 'leased' ||
        application.landOwnershipType == 'mixed' ||
        application.farmerCategory == 'tenant' ||
        application.farmerCategory == 'leaseholder';

    final requiresOwnership =
        application.landOwnershipType == 'mixed';

    return [

      const DocumentRequirement(
        type: 'profile_photo',
        title: 'Profile Photograph',
        description: 'A clear photograph of yourself',
        isRequired: true,
        maxSizeMB: 5,
        allowedExtensions: ['jpg', 'jpeg', 'png'],
      ),

      const DocumentRequirement(
        type: 'identity_proof',
        title: 'Identity Proof',
        description: 'Upload your selected identity proof',
        isRequired: true,
        maxSizeMB: 5,
        allowedExtensions: ['jpg', 'jpeg', 'png', 'pdf'],
      ),

      DocumentRequirement(
        type: 'land_ownership_proof',
        title: 'Land Ownership Proof',

        description: requiresOwnership
            ? 'Ownership proof is required for mixed land'
            : 'Ownership proof or cultivation proof',

        isRequired: requiresOwnership,

        maxSizeMB: 10,
        allowedExtensions: const [
          'jpg', 'jpeg', 'png', 'pdf',
        ],
      ),

      const DocumentRequirement(
        type: 'cultivation_proof',
        title: 'Cultivation Proof',
        description: 'Evidence of agricultural cultivation',
        isRequired: false,
        maxSizeMB: 10,
        allowedExtensions: ['jpg', 'jpeg', 'png', 'pdf'],
      ),

      DocumentRequirement(
        type: 'lease_agreement',
        title: 'Lease Agreement',
        description: 'Agreement for leased agricultural land',
        isRequired: requiresLease,
        maxSizeMB: 10,
        allowedExtensions: const [
          'jpg', 'jpeg', 'png', 'pdf',
        ],
      ),

      const DocumentRequirement(
        type: 'field_photo',
        title: 'Field Photograph',
        description: 'A recent photograph of your field',
        isRequired: true,
        maxSizeMB: 5,
        allowedExtensions: ['jpg', 'jpeg', 'png'],
      ),

      const DocumentRequirement(
        type: 'farmer_certificate',
        title: 'Farmer Certificate',
        description: 'Additional agricultural certification',
        isRequired: false,
        maxSizeMB: 10,
        allowedExtensions: ['jpg', 'jpeg', 'png', 'pdf'],
      ),

      const DocumentRequirement(
        type: 'other',
        title: 'Other Supporting Documents',
        description: 'Any additional supporting evidence',
        isRequired: false,
        maxSizeMB: 10,
        allowedExtensions: ['jpg', 'jpeg', 'png', 'pdf'],
      ),
    ];
  }
}