import 'dart:convert';
import 'dart:typed_data';
import 'package:flutter/foundation.dart';
import 'package:encrypt/encrypt.dart' as enc;
import 'package:pointycastle/export.dart' as pc;

class EncryptionService {
  /// Derives a 256-bit (32 bytes) AES key from the user PIN and a cryptographic salt using PBKDF2-HMAC-SHA256.
  static Uint8List deriveKey(String pin, Uint8List salt, {int iterations = 10000}) {
    final pbkdf2 = pc.PBKDF2KeyDerivator(pc.HMac(pc.SHA256Digest(), 64));
    final params = pc.Pbkdf2Parameters(salt, iterations, 32);
    pbkdf2.init(params);
    return pbkdf2.process(utf8.encode(pin));
  }

  /// Generates a secure random salt of given length (default 16 bytes).
  static Uint8List generateSalt([int length = 16]) {
    final secureRandom = pc.SecureRandom('Fortuna')..seed(
      pc.KeyParameter(Uint8List.fromList(List.generate(32, (i) => DateTime.now().microsecondsSinceEpoch % 256)))
    );
    return secureRandom.nextBytes(length);
  }

  /// Generates a secure random IV of given length (default 12 bytes for GCM).
  static Uint8List generateIv([int length = 12]) {
    final secureRandom = pc.SecureRandom('Fortuna')..seed(
      pc.KeyParameter(Uint8List.fromList(List.generate(32, (i) => (DateTime.now().microsecondsSinceEpoch + i) % 256)))
    );
    return secureRandom.nextBytes(length);
  }

  /// Synchronous AES-256-GCM encryption.
  static Uint8List encryptBytes(Uint8List plaintext, Uint8List key) {
    final iv = enc.IV(generateIv(12));
    final encKey = enc.Key(key);
    final bCrypt = enc.Encrypter(enc.AES(encKey, mode: enc.AESMode.gcm));
    
    final encrypted = bCrypt.encryptBytes(plaintext, iv: iv);
    
    // Format: [IV (12 bytes)] + [Ciphertext + Auth Tag]
    final result = Uint8List(iv.bytes.length + encrypted.bytes.length);
    result.setRange(0, iv.bytes.length, iv.bytes);
    result.setRange(iv.bytes.length, result.length, encrypted.bytes);
    return result;
  }

  /// Synchronous AES-256-GCM decryption.
  static Uint8List decryptBytes(Uint8List ciphertextWithIv, Uint8List key) {
    if (ciphertextWithIv.length < 12) {
      throw ArgumentError('Ciphertext too short');
    }
    final ivBytes = ciphertextWithIv.sublist(0, 12);
    final actualCiphertext = ciphertextWithIv.sublist(12);

    final iv = enc.IV(ivBytes);
    final encKey = enc.Key(key);
    final bCrypt = enc.Encrypter(enc.AES(encKey, mode: enc.AESMode.gcm));

    final decrypted = bCrypt.decryptBytes(enc.Encrypted(actualCiphertext), iv: iv);
    return Uint8List.fromList(decrypted);
  }

  /// High-performance asynchronous background isolate encryption.
  /// Never blocks the UI thread or freezes animations.
  static Future<Uint8List> encryptBytesAsync(Uint8List plaintext, Uint8List key) {
    return compute(_encryptWorker, {'plaintext': plaintext, 'key': key});
  }

  /// High-performance asynchronous background isolate decryption.
  /// Never blocks the UI thread or freezes animations.
  static Future<Uint8List> decryptBytesAsync(Uint8List ciphertext, Uint8List key) {
    return compute(_decryptWorker, {'ciphertext': ciphertext, 'key': key});
  }

  static Uint8List _encryptWorker(Map<String, dynamic> params) {
    return encryptBytes(params['plaintext'] as Uint8List, params['key'] as Uint8List);
  }

  static Uint8List _decryptWorker(Map<String, dynamic> params) {
    return decryptBytes(params['ciphertext'] as Uint8List, params['key'] as Uint8List);
  }

  /// Convenience method to encrypt string data.
  static String encryptString(String plaintext, Uint8List key) {
    final bytes = utf8.encode(plaintext);
    final encrypted = encryptBytes(Uint8List.fromList(bytes), key);
    return base64Encode(encrypted);
  }

  /// Convenience method to decrypt string data.
  static String decryptString(String ciphertextBase64, Uint8List key) {
    final bytes = base64Decode(ciphertextBase64);
    final decrypted = decryptBytes(bytes, key);
    return utf8.decode(decrypted);
  }
}
