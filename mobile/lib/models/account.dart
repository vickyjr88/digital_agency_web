import 'money.dart';

/// Who is signed in.
class Account {
  const Account({required this.email, this.name});
  final String email;
  final String? name;

  factory Account.fromJson(Map<String, dynamic> json) =>
      Account(email: asText(json['email']) ?? '', name: asText(json['name']));

  Map<String, dynamic> toJson() => {'email': email, 'name': name};

  String get label => (name != null && name!.trim().isNotEmpty) ? name!.trim() : email;
}
