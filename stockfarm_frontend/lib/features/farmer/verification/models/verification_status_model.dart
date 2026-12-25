import 'verification_application_model.dart';
import 'verification_document_model.dart';

class VerificationStatusModel {
  final String verificationStatus;

  final VerificationApplicationModel? application;

  final List<VerificationDocumentModel> documents;

  const VerificationStatusModel({
    required this.verificationStatus,
    required this.application,
    required this.documents,
  });

  factory VerificationStatusModel.fromJson(
    Map<String, dynamic> json,
  ) {
    final applicationJson = json['application'];

    final documentsJson =
        json['documents'] as List<dynamic>;

    return VerificationStatusModel(
      verificationStatus:
          json['verification_status'] as String,

      application: applicationJson == null
          ? null
          : VerificationApplicationModel.fromJson(
              applicationJson as Map<String, dynamic>,
            ),

      documents: documentsJson.map((document) {
        return VerificationDocumentModel.fromJson(
          document as Map<String, dynamic>,
        );
      }).toList(),
    );
  }

  bool get isUnverified =>
      verificationStatus == 'unverified';

  bool get isPending =>
      verificationStatus == 'pending';

  bool get isVerified =>
      verificationStatus == 'verified';

  bool get isRejected =>
      verificationStatus == 'rejected';

  bool get hasApplication => application != null;

  bool get hasDraft => application?.isDraft ?? false;

  bool get canRegisterFarm => isVerified;

  bool hasDocument(String documentType) {
    return documents.any(
      (document) => document.documentType == documentType,
    );
  }

  List<VerificationDocumentModel> getDocumentsByType(
    String documentType,
  ) {
    return documents.where(
      (document) => document.documentType == documentType,
    ).toList();
  }
}

