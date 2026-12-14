import 'dart:convert';
import 'dart:typed_data';
import 'package:uuid/uuid.dart';
import '../../core/storage/secure_storage_service.dart';

class NoteItem {
  final String id;
  String title;
  String content;
  int updatedAt;

  NoteItem({
    required this.id,
    required this.title,
    required this.content,
    required this.updatedAt,
  });

  Map<String, dynamic> toJson() => {
        'id': id,
        'title': title,
        'content': content,
        'updatedAt': updatedAt,
      };

  factory NoteItem.fromJson(Map<String, dynamic> json) => NoteItem(
        id: json['id'],
        title: json['title'],
        content: json['content'],
        updatedAt: json['updatedAt'],
      );
}

class NotesService {
  final SecureStorageService _storageService = SecureStorageService();
  final Uuid _uuid = Uuid();

  Future<List<NoteItem>> getNotes(Uint8List sessionKey) async {
    final jsonStr = await _storageService.readMetadata(sessionKey);
    if (jsonStr == null) return [];
    try {
      final data = jsonDecode(jsonStr);
      if (data is Map && data['notes'] is List) {
        return (data['notes'] as List)
            .map((n) => NoteItem.fromJson(n))
            .toList();
      }
    } catch (e) {
      // ignore
    }
    return [];
  }

  Future<void> saveNote(String? id, String title, String content, Uint8List sessionKey) async {
    final notes = await getNotes(sessionKey);
    final now = DateTime.now().millisecondsSinceEpoch;

    if (id == null) {
      notes.add(NoteItem(
        id: _uuid.v4(),
        title: title,
        content: content,
        updatedAt: now,
      ));
    } else {
      final index = notes.indexWhere((n) => n.id == id);
      if (index >= 0) {
        notes[index].title = title;
        notes[index].content = content;
        notes[index].updatedAt = now;
      }
    }

    await _saveAllNotes(notes, sessionKey);
  }

  Future<void> deleteNote(String id, Uint8List sessionKey) async {
    final notes = await getNotes(sessionKey);
    notes.removeWhere((n) => n.id == id);
    await _saveAllNotes(notes, sessionKey);
  }

  Future<void> _saveAllNotes(List<NoteItem> notes, Uint8List sessionKey) async {
    // Also we can maintain media metadata alongside notes or separate. Let's store as unified or structured JSON.
    final jsonStr = await _storageService.readMetadata(sessionKey);
    Map<String, dynamic> rootData = {};
    if (jsonStr != null) {
      try {
        rootData = jsonDecode(jsonStr);
      } catch (_) {}
    }
    rootData['notes'] = notes.map((n) => n.toJson()).toList();
    await _storageService.saveMetadata(jsonEncode(rootData), sessionKey);
  }
}
