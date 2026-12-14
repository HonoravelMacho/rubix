import 'dart:convert';
import 'dart:typed_data';
import 'package:flutter_test/flutter_test.dart';
import 'package:rubix/core/crypto/encryption_service.dart';

void main() {
  group('EncryptionService Tests', () {
    test('Key derivation and string encryption/decryption roundtrip', () {
      const pin = '123456';
      final salt = EncryptionService.generateSalt(16);
      final key = EncryptionService.deriveKey(pin, salt);

      expect(key.length, 32);

      const plaintext = 'Secret vault note content: Rubix is secure!';
      final encrypted = EncryptionService.encryptString(plaintext, key);
      final decrypted = EncryptionService.decryptString(encrypted, key);

      expect(decrypted, plaintext);
    });

    test('Bytes encryption/decryption roundtrip', () {
      const pin = '987654';
      final salt = EncryptionService.generateSalt(16);
      final key = EncryptionService.deriveKey(pin, salt);

      final plaintextBytes = utf8.encode('Binary blob test data');
      final encryptedBytes = EncryptionService.encryptBytes(Uint8List.fromList(plaintextBytes), key);
      final decryptedBytes = EncryptionService.decryptBytes(encryptedBytes, key);

      expect(utf8.decode(decryptedBytes), 'Binary blob test data');
    });
  });
}
