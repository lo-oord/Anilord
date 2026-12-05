import 'package:anilord/features/auth/domain/app_user.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('AppUser round-trips profileComplete through JSON', () {
    const AppUser user = AppUser(
      id: 'u1',
      displayName: 'Test',
      username: 'test',
      email: 't@x.com',
      emailVerified: false,
      profileComplete: false,
    );
    final AppUser restored = AppUser.fromJson(user.toJson());
    expect(restored.id, 'u1');
    expect(restored.emailVerified, false);
    expect(restored.profileComplete, false);
  });

  test('AppUser defaults profileComplete to true', () {
    final AppUser restored = AppUser.fromJson(const <String, Object?>{
      'id': 'u2',
      'displayName': 'X',
    });
    expect(restored.profileComplete, true);
    expect(restored.emailVerified, true);
  });
}
