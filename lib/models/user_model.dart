class UserModel {
  final int? userid;
  final String username;
  final String email;
  final String? password;
  final String? role;
  final String? team;
  final String? remark;
  final String? device;
  final int? auth_level; // Changed to int to match MySQL and Laravel Validator
  final String? phone;
  final String? createdAt;

  UserModel({
    this.userid,
    required this.username,
    required this.email,
    this.password,
    this.role,
    this.team,
    this.remark,
    this.device,
    this.auth_level,
    this.phone,
    this.createdAt,
  });

  Map<String, dynamic> toJson() => {
    if (userid != null) 'userid': userid,
    'username': username,
    'email': email,
    if (password != null && password!.isNotEmpty) 'password': password,
    if (role != null) 'role': role,
    if (team != null) 'team': team,
    if (remark != null) 'remark': remark,
    if (device != null) 'device': device,
    // Sending as int (default 3) to satisfy Laravel's integer validation
    'auth_level': auth_level ?? 3, 
    if (phone != null) 'phone': phone,
    // Using the exact name from your DB screenshot: image_257fc0.png
    if (createdAt != null) 'createdAt': createdAt,
  };

  factory UserModel.fromJson(Map<String, dynamic> json) => UserModel(
    userid: json['userid'] is int
        ? json['userid']
        : int.tryParse(json['userid'].toString()),
    username: json['username']?.toString() ?? '',
    email: json['email']?.toString() ?? '',
    password: json['password']?.toString(),
    role: json['role']?.toString(),
    team: json['team']?.toString(),
    remark: json['remark']?.toString(),
    device: json['device']?.toString(),
    // Parse auth_level as int
    auth_level: json['auth_level'] is int
        ? json['auth_level']
        : int.tryParse(json['auth_level'].toString()),
    phone: json['phone']?.toString(),
    // Matches 'createdAt' from your latest DB screenshot
    createdAt: json['createdAt']?.toString(),
  );
}