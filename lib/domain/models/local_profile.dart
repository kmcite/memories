/// The one local user on this device (vault password + display name).
class LocalProfile {
  static const localId = 1;

  int id;
  String username;
  String salt;
  String passwordHash;
  bool darkMode;

  LocalProfile({
    this.id = 0,
    this.username = '',
    this.salt = '',
    this.passwordHash = '',
    this.darkMode = false,
  });

  Map<String, dynamic> toJson() => {
        'id': id,
        'username': username,
        'email': '',
        'salt': salt,
        'passwordHash': passwordHash,
        'darkMode': darkMode,
      };

  factory LocalProfile.fromJson(Map<String, dynamic> json) => LocalProfile(
        id: json['id'] as int? ?? 0,
        username: json['username'] as String? ?? '',
        salt: json['salt'] as String? ?? '',
        passwordHash: json['passwordHash'] as String? ?? '',
        darkMode: json['darkMode'] as bool? ?? false,
      );
}