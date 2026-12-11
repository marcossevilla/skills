import 'package:shop/shop.dart';
import 'package:test/test.dart';

void main() {
  group(AuthRepository, () {
    test('signIn returns the user, first sign-in flag, and token', () async {
      final repository = AuthRepository();

      final (user, isFirstSignIn, token) = await repository.signIn(
        'ana@shop.dev',
        'secret',
      );

      expect(user.email, 'ana@shop.dev');
      expect(isFirstSignIn, isTrue);
      expect(token, 'token-ana@shop.dev');
    });
  });
}
