class ApprovedFarmModel {

  final int id;
  final String farmName;
  final double landArea;
  final String landAreaUnit;
  final String village;
  final String district;
  final String state;

  const ApprovedFarmModel({

    required this.id,
    required this.farmName,
    required this.landArea,
    required this.landAreaUnit,
    required this.village,
    required this.district,
    required this.state
  });

  factory ApprovedFarmModel.fromJson(
    Map<String, dynamic> json,
  ){
    return ApprovedFarmModel(
       id: int.parse(json['id'].toString()),
      farmName: json['farm_name'],
      landArea: double.parse(json['land_area'].toString(),),
      landAreaUnit: json['land_area_unit'],
      village: json['village'] ?? '',
      district: json['district'] ?? '',
      state: json['state'] ?? '',
    );
  }

  String get location => [
    village,
    district,
    state
  ].where((value) => value.isNotEmpty).join(',');

  String get formattedArea => '$landArea $landAreaUnit';
}