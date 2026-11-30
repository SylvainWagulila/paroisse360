import 'package:flutter_secure_storage/test/test_flutter_secure_storage_platform.dart';
import 'package:flutter_secure_storage_platform_interface/flutter_secure_storage_platform_interface.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:paroisse360/core/storage/token_storage.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late Map<String, String> data;
  late SecureTokenStorage storage;

  setUp(() {
    data = <String, String>{};
    FlutterSecureStoragePlatform.instance = TestFlutterSecureStoragePlatform(
      data,
    );
    storage = SecureTokenStorage();
  });

  test('écrit et relit le token dans le stockage sécurisé', () async {
    expect(await storage.readToken(), isNull);
    expect(await storage.hasToken(), isFalse);

    await storage.writeToken('token-123');

    expect(data[SecureTokenStorage.tokenKey], 'token-123');
    expect(await storage.readToken(), 'token-123');
    expect(await storage.hasToken(), isTrue);
  });

  test('supprime le token', () async {
    await storage.writeToken('token-123');

    await storage.clearToken();

    expect(await storage.readToken(), isNull);
    expect(await storage.hasToken(), isFalse);
    expect(data, isEmpty);
  });

  test('considère un token vide comme absent', () async {
    await storage.writeToken('   ');

    expect(await storage.hasToken(), isFalse);
  });
}
