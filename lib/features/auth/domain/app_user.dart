import 'package:flutter/foundation.dart';

/// The person using the app: a registered account or a guest.
@immutable
class AppUser {
  const AppUser({
    required this.id,
    required this.displayName,
    this.username,
    this.email,
    this.avatarUrl,
    this.isGuest = false,
  });

  /// The guest session. Guests can use the whole app and upgrade later.
  const AppUser.guest()
    : id = 'guest',
      displayName = '',
      username = null,
      email = null,
      avatarUrl = null,
      isGuest = true;

  final String id;
  final String displayName;

  /// Handle without the leading «@»; guests have none.
  final String? username;
  final String? email;
  final String? avatarUrl;
  final bool isGuest;

  AppUser copyWith({
    String? id,
    String? displayName,
    String? username,
    String? email,
    String? avatarUrl,
    bool? isGuest,
  }) {
    return AppUser(
      id: id ?? this.id,
      displayName: displayName ?? this.displayName,
      username: username ?? this.username,
      email: email ?? this.email,
      avatarUrl: avatarUrl ?? this.avatarUrl,
      isGuest: isGuest ?? this.isGuest,
    );
  }

  Map<String, Object?> toJson() => <String, Object?>{
    'id': id,
    'displayName': displayName,
    'username': username,
    'email': email,
    'avatarUrl': avatarUrl,
    'isGuest': isGuest,
  };

  static AppUser fromJson(Map<String, Object?> json) => AppUser(
    id: json['id'] as String? ?? '',
    displayName: json['displayName'] as String? ?? '',
    username: json['username'] as String?,
    email: json['email'] as String?,
    avatarUrl: json['avatarUrl'] as String?,
    isGuest: json['isGuest'] as bool? ?? false,
  );

  @override
  bool operator ==(Object other) =>
      other is AppUser &&
      other.id == id &&
      other.displayName == displayName &&
      other.username == username &&
      other.email == email &&
      other.avatarUrl == avatarUrl &&
      other.isGuest == isGuest;

  @override
  int get hashCode =>
      Object.hash(id, displayName, username, email, avatarUrl, isGuest);
}
