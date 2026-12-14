import 'dart:io';
import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:file_picker/file_picker.dart';
import 'package:image_picker/image_picker.dart';
import 'package:path_provider/path_provider.dart';
import 'package:open_filex/open_filex.dart';
import 'media_service.dart';
import '../vault_auth/vault_auth_controller.dart';

class MediaVaultScreen extends StatefulWidget {
  final Uint8List sessionKey;
  final MediaType mediaType;

  const MediaVaultScreen({
    Key? key,
    required this.sessionKey,
    required this.mediaType,
  }) : super(key: key);

  @override
  State<MediaVaultScreen> createState() => _MediaVaultScreenState();
}

class _MediaVaultScreenState extends State<MediaVaultScreen> {
  final MediaService _mediaService = MediaService();
  List<MediaItem> _allTypeItems = [];
  List<String> _folders = ['General'];
  String _selectedFolder = 'General';
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadMedia();
  }

  Future<void> _loadMedia() async {
    setState(() => _isLoading = true);
    final allItems = await _mediaService.getMediaItems(widget.sessionKey);
    final typeItems = allItems.where((item) => item.type == widget.mediaType).toList();
    final persistentFolders = await _mediaService.getFolders(widget.sessionKey);

    if (mounted) {
      setState(() {
        _allTypeItems = typeItems;
        _folders = persistentFolders;
        if (!_folders.contains(_selectedFolder)) {
          _selectedFolder = 'General';
        }
        _isLoading = false;
      });
    }
  }

  List<MediaItem> get _filteredItems {
    return _allTypeItems.where((item) => item.folderName == _selectedFolder).toList();
  }

  Future<void> _importFile() async {
    VaultAuthController.isExternalIntentActive = true;
    try {
      if (widget.mediaType == MediaType.image) {
        final picker = ImagePicker();
        final pickedFile = await picker.pickImage(source: ImageSource.gallery);
        if (pickedFile != null) {
          final bytes = await pickedFile.readAsBytes();
          setState(() => _isLoading = true);
          await _mediaService.addMedia(bytes, pickedFile.name, MediaType.image, widget.sessionKey, originalPath: pickedFile.path, folderName: _selectedFolder);
          await _loadMedia();
        }
      } else if (widget.mediaType == MediaType.video) {
        final picker = ImagePicker();
        final pickedFile = await picker.pickVideo(source: ImageSource.gallery);
        if (pickedFile != null) {
          final bytes = await pickedFile.readAsBytes();
          setState(() => _isLoading = true);
          await _mediaService.addMedia(bytes, pickedFile.name, MediaType.video, widget.sessionKey, originalPath: pickedFile.path, folderName: _selectedFolder);
          await _loadMedia();
        }
      } else {
        FileType fileType = FileType.audio;
        final result = await FilePicker.platform.pickFiles(type: fileType, withData: true);
        if (result != null && result.files.single.path != null) {
          final file = result.files.single;
          Uint8List? bytes = file.bytes;
          if (bytes == null && file.path != null) {
            bytes = await File(file.path!).readAsBytes();
          }
          if (bytes != null) {
            setState(() => _isLoading = true);
            await _mediaService.addMedia(bytes, file.name, MediaType.audio, widget.sessionKey, originalPath: file.path, folderName: _selectedFolder);
            await _loadMedia();
          }
        }
      }
    } finally {
      VaultAuthController.isExternalIntentActive = false;
    }
  }

  void _showCreateFolderDialog() {
    final controller = TextEditingController();
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: const Color(0xFF1E1E1E),
        title: const Text('Create New Folder', style: TextStyle(color: Colors.white)),
        content: TextField(
          controller: controller,
          style: const TextStyle(color: Colors.white),
          decoration: const InputDecoration(
            labelText: 'Folder Name',
            labelStyle: TextStyle(color: Colors.white60),
            enabledBorder: UnderlineInputBorder(borderSide: BorderSide(color: Colors.white24)),
            focusedBorder: UnderlineInputBorder(borderSide: BorderSide(color: Color(0xFFFF1744))),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel', style: TextStyle(color: Colors.white70)),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFF5A000A)),
            onPressed: () async {
              final folderName = controller.text.trim();
              if (folderName.isNotEmpty) {
                await _mediaService.createFolder(folderName, widget.sessionKey);
                Navigator.pop(context);
                await _loadMedia();
                setState(() {
                  _selectedFolder = folderName;
                });
              }
            },
            child: const Text('Create', style: TextStyle(color: Colors.white)),
          ),
        ],
      ),
    );
  }

  void _showItemOptions(MediaItem item) {
    showModalBottomSheet(
      context: context,
      backgroundColor: const Color(0xFF1E1E1E),
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(16))),
      builder: (context) => SafeArea(
        child: Wrap(
          children: [
            ListTile(
              leading: const Icon(Icons.edit, color: Colors.white),
              title: const Text('Rename', style: TextStyle(color: Colors.white)),
              onTap: () {
                Navigator.pop(context);
                _showRenameDialog(item);
              },
            ),
            ListTile(
              leading: const Icon(Icons.folder, color: Colors.white),
              title: const Text('Move to Folder', style: TextStyle(color: Colors.white)),
              onTap: () {
                Navigator.pop(context);
                _showMoveFolderDialog(item);
              },
            ),
            ListTile(
              leading: const Icon(Icons.file_download, color: Colors.greenAccent),
              title: const Text('Export / Restore to Device', style: TextStyle(color: Colors.white)),
              onTap: () async {
                Navigator.pop(context);
                final path = await _mediaService.exportMedia(item.fileId, item.name, widget.sessionKey);
                if (mounted && path != null) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(content: Text('Restored to: $path')),
                  );
                }
              },
            ),
            ListTile(
              leading: const Icon(Icons.delete, color: Colors.redAccent),
              title: const Text('Delete', style: TextStyle(color: Colors.redAccent)),
              onTap: () {
                Navigator.pop(context);
                _deleteItem(item.id, item.fileId);
              },
            ),
          ],
        ),
      ),
    );
  }

  void _showRenameDialog(MediaItem item) {
    final controller = TextEditingController(text: item.name);
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: const Color(0xFF1E1E1E),
        title: const Text('Rename Item', style: TextStyle(color: Colors.white)),
        content: TextField(
          controller: controller,
          style: const TextStyle(color: Colors.white),
          decoration: const InputDecoration(
            enabledBorder: UnderlineInputBorder(borderSide: BorderSide(color: Colors.white24)),
            focusedBorder: UnderlineInputBorder(borderSide: BorderSide(color: Color(0xFFFF1744))),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel', style: TextStyle(color: Colors.white70)),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFF5A000A)),
            onPressed: () async {
              final newName = controller.text.trim();
              if (newName.isNotEmpty) {
                await _mediaService.renameMedia(item.id, newName, widget.sessionKey);
                Navigator.pop(context);
                _loadMedia();
              }
            },
            child: const Text('Save', style: TextStyle(color: Colors.white)),
          ),
        ],
      ),
    );
  }

  void _showMoveFolderDialog(MediaItem item) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: const Color(0xFF1E1E1E),
        title: const Text('Move to Folder', style: TextStyle(color: Colors.white)),
        content: SizedBox(
          width: double.maxFinite,
          child: ListView.builder(
            shrinkWrap: true,
            itemCount: _folders.length,
            itemBuilder: (context, index) {
              final folder = _folders[index];
              return ListTile(
                title: Text(folder, style: const TextStyle(color: Colors.white)),
                trailing: item.folderName == folder ? const Icon(Icons.check, color: Color(0xFFFF1744)) : null,
                onTap: () async {
                  await _mediaService.moveMediaToFolder(item.id, folder, widget.sessionKey);
                  Navigator.pop(context);
                  _loadMedia();
                },
              );
            },
          ),
        ),
      ),
    );
  }

  Future<void> _viewItem(MediaItem item) async {
    // Show Sci-Fi Red Loading Dialog with progress feedback
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => const AlertDialog(
        backgroundColor: Color(0xFF0D0002),
        content: Row(
          children: [
            CircularProgressIndicator(color: Color(0xFFFF1744)),
            SizedBox(width: 24),
            Text('DECRYPTING PAYLOAD...', style: TextStyle(color: Colors.redAccent, fontFamily: 'monospace')),
          ],
        ),
      ),
    );

    try {
      final decryptedBytes = await _mediaService.decryptMediaBytes(item.fileId, widget.sessionKey);
      final tempDir = await getTemporaryDirectory();
      final tempFile = File('${tempDir.path}/${item.id}_${item.name}');
      await tempFile.writeAsBytes(decryptedBytes);

      if (mounted) {
        Navigator.pop(context); // Dismiss loading dialog
      }

      await OpenFilex.open(tempFile.path);
    } catch (e) {
      if (mounted) {
        Navigator.pop(context);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error opening file: $e')),
        );
      }
    }
  }

  Future<void> _deleteItem(String id, String fileId) async {
    await _mediaService.deleteMedia(id, fileId, widget.sessionKey);
    _loadMedia();
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return const Center(child: CircularProgressIndicator(color: Color(0xFFFF1744)));
    }

    final items = _filteredItems;

    return ColoredBox(
      color: const Color(0xFF121212),
      child: Column(
        children: [
          // Folder Bar / Chips
          Container(
            height: 56,
            padding: const EdgeInsets.symmetric(horizontal: 12),
            child: ListView(
              scrollDirection: Axis.horizontal,
              children: [
                ..._folders.map((folder) => Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 8),
                      child: ChoiceChip(
                        label: Text(folder, style: TextStyle(color: _selectedFolder == folder ? Colors.white : Colors.red[300])),
                        selected: _selectedFolder == folder,
                        selectedColor: const Color(0xFF5A000A),
                        backgroundColor: const Color(0xFF1A0002),
                        side: BorderSide(color: _selectedFolder == folder ? Colors.redAccent : Colors.red[950]!),
                        onSelected: (selected) {
                          if (selected) setState(() => _selectedFolder = folder);
                        },
                      ),
                    )),
                ActionChip(
                  avatar: const Icon(Icons.create_new_folder, color: Colors.redAccent, size: 18),
                  label: const Text('New Folder', style: TextStyle(color: Colors.redAccent)),
                  backgroundColor: const Color(0xFF1A0002),
                  side: BorderSide(color: Colors.red[900]!),
                  onPressed: _showCreateFolderDialog,
                ),
              ],
            ),
          ),
          const Divider(color: Color(0xFF50000A), height: 1),
          // Items Grid / List
          Expanded(
            child: items.isEmpty
                ? Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(
                          widget.mediaType == MediaType.image
                              ? Icons.image_outlined
                              : widget.mediaType == MediaType.video
                                  ? Icons.videocam_outlined
                                  : Icons.audiotrack_outlined,
                          size: 64,
                          color: Colors.red[900],
                        ),
                        const SizedBox(height: 16),
                        Text(
                          'No items in folder "$_selectedFolder".',
                          style: TextStyle(color: Colors.red[300], fontSize: 16, fontFamily: 'monospace'),
                        ),
                        const SizedBox(height: 24),
                        ElevatedButton.icon(
                          style: ElevatedButton.styleFrom(
                            backgroundColor: const Color(0xFF3B0005),
                            foregroundColor: Colors.redAccent,
                            side: const BorderSide(color: Colors.redAccent, width: 1),
                          ),
                          onPressed: _importFile,
                          icon: const Icon(Icons.add),
                          label: Text('IMPORT ${widget.mediaType.name.toUpperCase()}'),
                        ),
                      ],
                    ),
                  )
                : widget.mediaType == MediaType.image
                    ? GridView.builder(
                        padding: const EdgeInsets.all(16),
                        gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                          crossAxisCount: 3,
                          crossAxisSpacing: 12,
                          mainAxisSpacing: 12,
                        ),
                        itemCount: items.length,
                        itemBuilder: (context, index) {
                          final item = items[index];
                          return GestureDetector(
                            onTap: () => _viewItem(item),
                            onLongPress: () => _showItemOptions(item),
                            child: Container(
                              decoration: BoxDecoration(
                                color: const Color(0xFF1A0002),
                                borderRadius: BorderRadius.circular(10),
                                border: Border.all(color: Colors.red[900]!, width: 1.5),
                              ),
                              child: Stack(
                                children: [
                                  const Center(child: Icon(Icons.image, color: Colors.redAccent, size: 36)),
                                  Positioned(
                                    bottom: 4,
                                    left: 4,
                                    right: 4,
                                    child: Text(
                                      item.name,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      textAlign: TextAlign.center,
                                      style: const TextStyle(fontSize: 10, color: Colors.white70, fontFamily: 'monospace'),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          );
                        },
                      )
                    : ListView.builder(
                        padding: const EdgeInsets.all(16),
                        itemCount: items.length,
                        itemBuilder: (context, index) {
                          final item = items[index];
                          return Card(
                            color: const Color(0xFF1A0002),
                            margin: const EdgeInsets.only(bottom: 12),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(10),
                              side: BorderSide(color: Colors.red[900]!, width: 1),
                            ),
                            child: ListTile(
                              leading: Icon(
                                widget.mediaType == MediaType.video ? Icons.videocam : Icons.audiotrack,
                                color: const Color(0xFFFF1744),
                              ),
                              title: Text(
                                item.name,
                                style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontFamily: 'monospace'),
                              ),
                              subtitle: Text(
                                'Folder: ${item.folderName}',
                                style: TextStyle(color: Colors.red[300], fontSize: 11, fontFamily: 'monospace'),
                              ),
                              onTap: () => _viewItem(item),
                              trailing: IconButton(
                                icon: const Icon(Icons.more_vert, color: Colors.white70),
                                onPressed: () => _showItemOptions(item),
                              ),
                            ),
                          );
                        },
                      ),
          ),
        ],
      ),
    );
  }
}
