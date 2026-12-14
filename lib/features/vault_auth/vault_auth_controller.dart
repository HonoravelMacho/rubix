import 'dart:convert';
import 'dart:typed_data';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../core/crypto/encryption_service.dart';

class VaultAuthController extends ChangeNotifier {
  static bool isExternalIntentActive = false;
  static const String _keySalt = 'rubix_pin_salt';
  static const String _keyVerifier = 'rubix_pin_verifier';
  static const String _keyHasPin = 'rubix_has_pin';

  Uint8List? _sessionKey;
  bool _isVaultOpen = false;

  bool get isVaultOpen => _isVaultOpen;
  Uint8List? get sessionKey => _sessionKey;

  /// Checks if a PIN has already been configured (onboarding complete).
  Future<bool> hasPinConfigured() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getBool(_keyHasPin) ?? false;
  }

  /// Sets up a new PIN during onboarding.
  Future<void> setupPin(String pin) async {
    final prefs = await SharedPreferences.getInstance();
    final salt = EncryptionService.generateSalt(16);
    final key = EncryptionService.deriveKey(pin, salt);

    // Create a verifier string encrypted with the derived key
    const testString = 'rubix_verify_ok';
    final verifierEncrypted = EncryptionService.encryptString(testString, key);

    await prefs.setString(_keySalt, base64Encode(salt));
    await prefs.setString(_keyVerifier, verifierEncrypted);
    await prefs.setBool(_keyHasPin, true);
  }

  /// Verifies entered PIN. If valid, derives and stores session key in memory, and opens vault.
  Future<bool> verifyAndOpenVault(String pin) async {
    final prefs = await SharedPreferences.getInstance();
    final saltBase64 = prefs.getString(_keySalt);
    final verifierEncrypted = prefs.getString(_keyVerifier);

    if (saltBase64 == null || verifierEncrypted == null) {
      return false;
    }

    try {
      final salt = base64Decode(saltBase64);
      final key = EncryptionService.deriveKey(pin, salt);
      final decrypted = EncryptionService.decryptString(verifierEncrypted, key);

      if (decrypted == 'rubix_verify_ok') {
        _sessionKey = key;
        _isVaultOpen = true;
        notifyListeners();
        return true;
      }
    } catch (e) {
      // Decryption failed -> incorrect PIN
    }
    return false;
  }

  /// Locks the vault and wipes the session key from memory.
  void lockVault() {
    if (_sessionKey != null) {
      // Zero out key bytes in memory for security
      for (int i = 0; i < _sessionKey!.length; i++) {
        _sessionKey![i] = 0;
      }
      _sessionKey = null;
    }
    _isVaultOpen = false;
    notifyListeners();
  }
}
