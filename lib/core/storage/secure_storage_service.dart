import 'dart:io';
import 'dart:typed_data';
import 'package:path_provider/path_provider.dart';
import 'package:uuid/uuid.dart';
import '../crypto/encryption_service.dart';

class SecureStorageService {
  static const String _vaultFolder = 'rubix_vault';
  static const String _metadataFile = 'vault_metadata.enc';
  final Uuid _uuid = Uuid();

  /// Gets the secure vault directory in app documents.
  Future<Directory> _getVaultDir() async {
    final appDocDir = await getApplicationDocumentsDirectory();
    final dir = Directory('${appDocDir.path}/$_vaultFolder');
    if (!await dir.exists()) {
      await dir.create(recursive: true);
    }
    return dir;
  }

  /// Saves an encrypted media file blob to storage.
  Future<String> saveEncryptedBlob(Uint8List plaintextBytes, Uint8List sessionKey, String extension) async {
    final dir = await _getVaultDir();
    final fileId = '${_uuid.v4()}.$extension.enc';
    final file = File('${dir.path}/$fileId');

    final encryptedBytes = await EncryptionService.encryptBytesAsync(plaintextBytes, sessionKey);
    await file.writeAsBytes(encryptedBytes);
    return fileId;
  }

  /// Reads and decrypts an encrypted media file blob.
  Future<Uint8List> readEncryptedBlob(String fileId, Uint8List sessionKey) async {
    final dir = await _getVaultDir();
    final file = File('${dir.path}/$fileId');
    if (!await file.exists()) {
      throw FileSystemException('Encrypted file not found', file.path);
    }
    final encryptedBytes = await file.readAsBytes();
    return await EncryptionService.decryptBytesAsync(encryptedBytes, sessionKey);
  }

  /// Deletes an encrypted file blob.
  Future<void> deleteEncryptedBlob(String fileId) async {
    final dir = await _getVaultDir();
    final file = File('${dir.path}/$fileId');
    if (await file.exists()) {
      await file.delete();
    }
  }

  /// Saves metadata (JSON string) encrypted with session key.
  Future<void> saveMetadata(String jsonString, Uint8List sessionKey) async {
    final dir = await _getVaultDir();
    final file = File('${dir.path}/$_metadataFile');
    final encryptedStr = EncryptionService.encryptString(jsonString, sessionKey);
    await file.writeAsString(encryptedStr);
  }

  /// Reads and decrypts metadata JSON string. Returns null if not found.
  Future<String?> readMetadata(Uint8List sessionKey) async {
    final dir = await _getVaultDir();
    final file = File('${dir.path}/$_metadataFile');
    if (!await file.exists()) {
      return null;
    }
    try {
      final encryptedStr = await file.readAsString();
      return EncryptionService.decryptString(encryptedStr, sessionKey);
    } catch (e) {
      return null;
    }
  }
}
