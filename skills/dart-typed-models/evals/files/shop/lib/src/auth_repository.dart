import 'package:shop/src/user.dart';

class AuthRepository {
  final Map<String, String> _passwords = {'ana@shop.dev': 'secret'};
  final Set<String> _seen = {};

  Future<(User, bool, String)> signIn(String email, String password) async {
    if (_passwords[email] != password) {
      throw StateError('Wrong email or password');
    }
    final isFirstSignIn = _seen.add(email);
    return (
      User(id: email.hashCode.toString(), email: email),
      isFirstSignIn,
      'token-$email',
    );
  }
}
