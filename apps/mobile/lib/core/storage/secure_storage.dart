import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import '../network/api_client.dart';

// Auth token storage keys
const kAccessToken  = 'access_token';
const kRefreshToken = 'refresh_token';
const kUserId       = 'user_id';
const kUserPhone    = 'user_phone';
const kUserName     = 'user_name';

final secureStorageActionsProvider = Provider((ref) {
  return SecureStorageActions(ref.read(secureStorageProvider));
});

class SecureStorageActions {
  final FlutterSecureStorage _storage;
  SecureStorageActions(this._storage);

  Future<void> saveAuth({
    required String accessToken,
    required String refreshToken,
    required String userId,
    required String phone,
    required String name,
  }) async {
    await Future.wait([
      _storage.write(key: kAccessToken,  value: accessToken),
      _storage.write(key: kRefreshToken, value: refreshToken),
      _storage.write(key: kUserId,       value: userId),
      _storage.write(key: kUserPhone,    value: phone),
      _storage.write(key: kUserName,     value: name),
    ]);
  }

  Future<void> clearAuth() => _storage.deleteAll();

  Future<String?> get accessToken  => _storage.read(key: kAccessToken);
  Future<String?> get refreshToken => _storage.read(key: kRefreshToken);
  Future<String?> get userId       => _storage.read(key: kUserId);
  Future<String?> get userPhone    => _storage.read(key: kUserPhone);
  Future<String?> get userName     => _storage.read(key: kUserName);

  Future<bool> get isLoggedIn async {
    final token = await accessToken;
    return token != null && token.isNotEmpty;
  }

  /// Generic key-value read (e.g. for language preference)
  Future<String?> read(String key) => _storage.read(key: key);
}
