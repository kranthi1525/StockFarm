class AgreementConditionModel{

  final String title;
  final String description;

  const AgreementConditionModel({
    required this.title,
    required this.description,
  });

  factory AgreementConditionModel.fromJson(
    Map<String, dynamic> json,
  ) {

    return  AgreementConditionModel(
      title: json['title'].toString(), 
      description: json['description'].toString(),
    );
  }
}

class PurchaseAgreementModel {
  final String version;

  final String title;

  final List<AgreementConditionModel> conditions;

  final int maximumDisasterCompensationPercentage;
  final int reservationMinutes;

  const PurchaseAgreementModel({
    required this.version,
    required this.title,
    required this.conditions,
    required this.maximumDisasterCompensationPercentage,
    required this.reservationMinutes
  });

  factory PurchaseAgreementModel.fromJson(
    Map<String, dynamic> json,
  ) {

    return PurchaseAgreementModel(
      version: json['version'] as String, 
      title: json['title'].toString(), 
      conditions: (json['conditions'] as List).map(
        (item) => AgreementConditionModel.fromJson(
          Map<String, dynamic>.from(item)
        )
      ).toList(),
        maximumDisasterCompensationPercentage:
          int.parse(
        json['maximum_disaster_compensation_percentage']
            .toString(),
      ),

      reservationMinutes: int.parse(
        json['reservation_minutes'].toString(),
      ),
    );
  }
}