import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:path_provider/path_provider.dart';
import 'package:uuid/uuid.dart';
import '../../core/storage/secure_storage_service.dart';
import '../../core/crypto/encryption_service.dart';

enum MediaType { image, video, audio }

class MediaItem {
  final String id;
  final String fileId;
  String name;
  final MediaType type;
  final int createdAt;
  String folderName;

  MediaItem({
    required this.id,
    required this.fileId,
    required this.name,
    required this.type,
    required this.createdAt,
    this.folderName = 'General',
  });

  Map<String, dynamic> toJson() => {
        'id': id,
        'fileId': fileId,
        'name': name,
        'type': type.index,
        'createdAt': createdAt,
        'folderName': folderName,
      };

  factory MediaItem.fromJson(Map<String, dynamic> json) => MediaItem(
        id: json['id'],
        fileId: json['fileId'],
        name: json['name'],
        type: MediaType.values[json['type']],
        createdAt: json['createdAt'],
        folderName: json['folderName'] ?? 'General',
      );
}

class MediaService {
  final SecureStorageService _storageService = SecureStorageService();
  final Uuid _uuid = Uuid();
  static const MethodChannel _platformChannel = MethodChannel('com.rubix.vault/media');

  // In-memory cache for lightning-fast subsequent opens (0 lag)
  static final Map<String, Uint8List> _decryptedCache = {};

  Future<List<MediaItem>> getMediaItems(Uint8List sessionKey) async {
    final jsonStr = await _storageService.readMetadata(sessionKey);
    if (jsonStr == null) return [];
    try {
      final data = jsonDecode(jsonStr);
      if (data is Map && data['media'] is List) {
        return (data['media'] as List)
            .map((m) => MediaItem.fromJson(m))
            .toList();
      }
    } catch (e) {
      // ignore
    }
    return [];
  }

  Future<List<String>> getFolders(Uint8List sessionKey) async {
    final jsonStr = await _storageService.readMetadata(sessionKey);
    if (jsonStr == null) return ['General'];
    try {
      final data = jsonDecode(jsonStr);
      if (data is Map && data['folders'] is List) {
        final list = (data['folders'] as List).map((f) => f.toString()).toList();
        if (!list.contains('General')) list.insert(0, 'General');
        return list;
      }
    } catch (_) {}
    return ['General'];
  }

  Future<void> createFolder(String folderName, Uint8List sessionKey) async {
    final folders = await getFolders(sessionKey);
    if (!folders.contains(folderName)) {
      folders.add(folderName);
      final jsonStr = await _storageService.readMetadata(sessionKey);
      Map<String, dynamic> rootData = {};
      if (jsonStr != null) {
        try {
          rootData = jsonDecode(jsonStr);
        } catch (_) {}
      }
      rootData['folders'] = folders;
      await _storageService.saveMetadata(jsonEncode(rootData), sessionKey);
    }
  }

  Future<void> addMedia(Uint8List bytes, String fileName, MediaType type, Uint8List sessionKey, {String? originalPath, String folderName = 'General'}) async {
    final extension = fileName.split('.').last;
    final fileId = await _storageService.saveEncryptedBlob(bytes, sessionKey, extension);
    
    await createFolder(folderName, sessionKey);

    final items = await getMediaItems(sessionKey);
    items.add(MediaItem(
      id: _uuid.v4(),
      fileId: fileId,
      name: fileName,
      type: type,
      createdAt: DateTime.now().millisecondsSinceEpoch,
      folderName: folderName,
    ));

    await _saveAllMedia(items, sessionKey);

    // True private vault: securely wipe from public gallery / MediaStore / storage
    if (originalPath != null) {
      try {
        await _platformChannel.invokeMethod('deleteFromGallery', {'path': originalPath});
      } catch (_) {
        try {
          final file = File(originalPath);
          if (await file.exists()) {
            await file.delete();
          }
        } catch (_) {}
      }
    }
  }

  Future<String?> exportMedia(String fileId, String fileName, Uint8List sessionKey) async {
    final bytes = await decryptMediaBytes(fileId, sessionKey);
    Directory? extDir;
    try {
      extDir = Directory('/storage/emulated/0/Download');
      if (!await extDir.exists()) {
        extDir = await getExternalStorageDirectory();
      }
    } catch (_) {
      extDir = await getApplicationDocumentsDirectory();
    }

    if (extDir != null) {
      if (!await extDir.exists()) {
        await extDir.create(recursive: true);
      }
      final exportedFile = File('${extDir.path}/Rubix_Restored_$fileName');
      await exportedFile.writeAsBytes(bytes);
      return exportedFile.path;
    }
    return null;
  }

  Future<void> renameMedia(String id, String newName, Uint8List sessionKey) async {
    final items = await getMediaItems(sessionKey);
    final index = items.indexWhere((m) => m.id == id);
    if (index >= 0) {
      items[index].name = newName;
      await _saveAllMedia(items, sessionKey);
    }
  }

  Future<void> moveMediaToFolder(String id, String newFolder, Uint8List sessionKey) async {
    await createFolder(newFolder, sessionKey);
    final items = await getMediaItems(sessionKey);
    final index = items.indexWhere((m) => m.id == id);
    if (index >= 0) {
      items[index].folderName = newFolder;
      await _saveAllMedia(items, sessionKey);
    }
  }

  Future<void> deleteMedia(String id, String fileId, Uint8List sessionKey) async {
    _decryptedCache.remove(fileId);
    await _storageService.deleteEncryptedBlob(fileId);
    final items = await getMediaItems(sessionKey);
    items.removeWhere((m) => m.id == id);
    await _saveAllMedia(items, sessionKey);
  }

  Future<Uint8List> decryptMediaBytes(String fileId, Uint8List sessionKey) async {
    if (_decryptedCache.containsKey(fileId)) {
      return _decryptedCache[fileId]!;
    }

    final ciphertext = await _storageService.readEncryptedBlob(fileId, sessionKey);
    final decrypted = await compute(_decryptInBackground, {'ciphertext': ciphertext, 'key': sessionKey});
    _decryptedCache[fileId] = decrypted;
    return decrypted;
  }

  static Uint8List _decryptInBackground(Map<String, dynamic> params) {
    final Uint8List ciphertext = params['ciphertext'];
    final Uint8List key = params['key'];
    return EncryptionService.decryptBytes(ciphertext, key);
  }

  Future<void> _saveAllMedia(List<MediaItem> items, Uint8List sessionKey) async {
    final jsonStr = await _storageService.readMetadata(sessionKey);
    Map<String, dynamic> rootData = {};
    if (jsonStr != null) {
      try {
        rootData = jsonDecode(jsonStr);
      } catch (_) {}
    }
    rootData['media'] = items.map((m) => m.toJson()).toList();
    await _storageService.saveMetadata(jsonEncode(rootData), sessionKey);
  }
}
