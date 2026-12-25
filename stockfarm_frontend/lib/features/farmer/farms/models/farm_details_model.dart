import 'farm_document_model.dart';
import 'farm_model.dart';

class FarmDetailsModel {


  final FarmModel farm;

  final List<FarmDocumentModel> documents;

  final bool isEditable;

  const FarmDetailsModel({
    required this.farm,

    required this.documents,

    required this.isEditable,
  });

  factory FarmDetailsModel.fromJson(

    Map<String, dynamic> json,
  ) {

    return FarmDetailsModel(
      farm: FarmModel.fromJson(json['farm'] as Map<String, dynamic>), 
      documents: (
            json['documents'] as List<dynamic>? ?? []
          ).map((document) {

            return FarmDocumentModel.fromJson(
              document as Map<String, dynamic>,
            );

          }).toList(),

      isEditable: json['is_editable'] == true,
        
    );
  }

  int get totalDocuments => documents.length;

  int get totalDocumentsSize => documents.fold(
        0,
        (total, document) => total + document.fileSize,
      );

  bool hasDocument(String documentType){

    return documents.any(
      (document) => document.documentType == documentType,
    );
  }

  List<FarmDocumentModel> getDocumentsByType(
    String documentType,
  ) {

    return documents.where(
      (document) => document.documentType == documentType,
    ).toList();
  }

  List<String> get missingDocuments{

    final missing = <String>[];

    if(!hasDocument('farm_photo')){
      missing.add('Farm Photograph');
    }

    final hasOwnershipProof = hasDocument('land_ownership_proof');

    final hasCultivationProof = hasDocument('cultivation_proof');

    if (farm.ownershipType == 'mixed') {

      if (!hasOwnershipProof) {

        missing.add('Land Ownership Proof');
      }

    } else if (
        !hasOwnershipProof &&
        !hasCultivationProof
    ) {

      missing.add(
        'Land Ownership or Cultivation Proof',
      );
    }

    if( farm.ownershipType == 'leased' || farm.ownershipType == 'mixed') {

      if(!hasDocument('lease_agreement')){

        missing.add('Lease Agreement');
      }
    }

    return missing;

  }

  bool get canSubmit => isEditable && missingDocuments.isEmpty;
}