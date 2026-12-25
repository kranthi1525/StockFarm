class UserModel{
  final int id;
  final String fullName;
  final String email;
  final String phone;
  final String role;
  final String status;

  const UserModel({
    required this.id,
    required this.fullName,
    required this.email,
    required this.phone,
    required this.role,
    required this.status,
  });

  factory UserModel.fromJson(
    Map<String, dynamic> json,
  ){
    return UserModel(
      id: int.parse(json['id'].toString()),
      fullName: json['full_name'] as String,
      email: json['email'] as String,
      phone: json['phone'] as String,
      role: json['role'] as String,
      status: json['status'] as String,
    );
  }

  Map<String, dynamic> toJson(){
    return {
      'id': id,
      'full_name': fullName,
      'email': email,
      'phone': phone,
      'role': role,
      'status': status,
    };
  }

  bool get isFarmer => role == 'farmer';            

  bool get isCustomer => role == 'customer';

  bool get isAdmin => role == 'admin';
}