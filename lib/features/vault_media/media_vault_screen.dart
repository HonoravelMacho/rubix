import 'dart:io';
import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:file_picker/file_picker.dart';
import 'package:image_picker/image_picker.dart';
import 'package:path_provider/path_provider.dart';
import 'package:video_player/video_player.dart';
import 'package:audioplayers/audioplayers.dart';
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
  bool _isProcessing = false;
  String _processingMessage = '';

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
    setState(() {
      _isProcessing = true;
      _processingMessage = 'SECURING & ENCRYPTING MEDIA...';
    });

    try {
      if (widget.mediaType == MediaType.image) {
        final picker = ImagePicker();
        final pickedFile = await picker.pickImage(source: ImageSource.gallery);
        if (pickedFile != null) {
          final bytes = await pickedFile.readAsBytes();
          await _mediaService.addMedia(bytes, pickedFile.name, MediaType.image, widget.sessionKey, originalPath: pickedFile.path, folderName: _selectedFolder);
          await _loadMedia();
        }
      } else if (widget.mediaType == MediaType.video) {
        final picker = ImagePicker();
        final pickedFile = await picker.pickVideo(source: ImageSource.gallery);
        if (pickedFile != null) {
          final bytes = await pickedFile.readAsBytes();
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
            await _mediaService.addMedia(bytes, file.name, MediaType.audio, widget.sessionKey, originalPath: file.path, folderName: _selectedFolder);
            await _loadMedia();
          }
        }
      }
    } finally {
      VaultAuthController.isExternalIntentActive = false;
      if (mounted) {
        setState(() => _isProcessing = false);
      }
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
                setState(() {
                  _isProcessing = true;
                  _processingMessage = 'EXPORTING FILE...';
                });
                final path = await _mediaService.exportMedia(item.fileId, item.name, widget.sessionKey);
                setState(() => _isProcessing = false);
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
    setState(() {
      _isProcessing = true;
      _processingMessage = 'DECRYPTING SECURE STREAM...';
    });

    try {
      final decryptedBytes = await _mediaService.decryptMediaBytes(item.fileId, widget.sessionKey);
      setState(() => _isProcessing = false);

      if (!mounted) return;

      if (widget.mediaType == MediaType.image) {
        showDialog(
          context: context,
          builder: (context) => _FullscreenImageViewer(bytes: decryptedBytes, title: item.name),
        );
      } else if (widget.mediaType == MediaType.video) {
        final tempDir = await getTemporaryDirectory();
        final tempFile = File('${tempDir.path}/${item.id}_${item.name}');
        await tempFile.writeAsBytes(decryptedBytes);

        if (!mounted) return;
        showDialog(
          context: context,
          builder: (context) => _VideoPlayerDialog(file: tempFile, title: item.name),
        );
      } else if (widget.mediaType == MediaType.audio) {
        final tempDir = await getTemporaryDirectory();
        final tempFile = File('${tempDir.path}/${item.id}_${item.name}');
        await tempFile.writeAsBytes(decryptedBytes);

        if (!mounted) return;
        showDialog(
          context: context,
          builder: (context) => _AudioPlayerDialog(file: tempFile, title: item.name),
        );
      }
    } catch (e) {
      setState(() => _isProcessing = false);
      if (mounted) {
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

    return Stack(
      children: [
        Container(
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
        ),
        if (_isProcessing)
          Container(
            color: Colors.black87,
            child: Center(
              child: Card(
                color: const Color(0xFF1E1E1E),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(16),
                  side: const BorderSide(color: Color(0xFFFF1744), width: 1.5),
                ),
                child: Padding(
                  padding: const EdgeInsets.all(28.0),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const SizedBox(
                        width: 48,
                        height: 48,
                        child: CircularProgressIndicator(
                          strokeWidth: 4,
                          valueColor: AlwaysStoppedAnimation<Color>(Color(0xFFFF1744)),
                        ),
                      ),
                      const SizedBox(height: 24),
                      Text(
                        _processingMessage,
                        style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontFamily: 'monospace', fontSize: 13, letterSpacing: 1.2),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
      ],
    );
  }
}

class _FullscreenImageViewer extends StatelessWidget {
  final Uint8List bytes;
  final String title;

  const _FullscreenImageViewer({Key? key, required this.bytes, required this.title}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return Dialog.fullscreen(
      backgroundColor: Colors.black,
      child: Stack(
        children: [
          Center(
            child: InteractiveViewer(
              minScale: 0.5,
              maxScale: 5.0,
              child: Image.memory(
                bytes,
                fit: BoxFit.contain,
              ),
            ),
          ),
          Positioned(
            top: 40,
            left: 16,
            right: 16,
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Expanded(
                  child: Text(
                    title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(color: Colors.white, fontSize: 16, fontFamily: 'monospace', fontWeight: FontWeight.bold),
                  ),
                ),
                IconButton(
                  icon: const Icon(Icons.close, color: Colors.white, size: 30),
                  onPressed: () => Navigator.pop(context),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _VideoPlayerDialog extends StatefulWidget {
  final File file;
  final String title;

  const _VideoPlayerDialog({Key? key, required this.file, required this.title}) : super(key: key);

  @override
  State<_VideoPlayerDialog> createState() => _VideoPlayerDialogState();
}

class _VideoPlayerDialogState extends State<_VideoPlayerDialog> {
  late VideoPlayerController _controller;
  bool _isInitialized = false;

  @override
  void initState() {
    super.initState();
    _controller = VideoPlayerController.file(widget.file)
      ..initialize().then((_) {
        setState(() {
          _isInitialized = true;
          _controller.play();
        });
      });
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      backgroundColor: const Color(0xFF0D0002),
      title: Text(widget.title, style: const TextStyle(color: Colors.white, fontFamily: 'monospace', fontSize: 16)),
      content: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 500, maxHeight: 400),
        child: _isInitialized
            ? AspectRatio(
                aspectRatio: _controller.value.aspectRatio,
                child: VideoPlayer(_controller),
              )
            : const Center(child: CircularProgressIndicator(color: Color(0xFFFF1744))),
      ),
      actions: [
        IconButton(
          icon: Icon(_controller.value.isPlaying ? Icons.pause : Icons.play_arrow, color: Colors.redAccent),
          onPressed: () {
            setState(() {
              _controller.value.isPlaying ? _controller.pause() : _controller.play();
            });
          },
        ),
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Close', style: TextStyle(color: Colors.redAccent)),
        ),
      ],
    );
  }
}

class _AudioPlayerDialog extends StatefulWidget {
  final File file;
  final String title;

  const _AudioPlayerDialog({Key? key, required this.file, required this.title}) : super(key: key);

  @override
  State<_AudioPlayerDialog> createState() => _AudioPlayerDialogState();
}

class _AudioPlayerDialogState extends State<_AudioPlayerDialog> {
  final AudioPlayer _audioPlayer = AudioPlayer();
  bool _isPlaying = false;

  @override
  void initState() {
    super.initState();
    _playAudio();
  }

  Future<void> _playAudio() async {
    await _audioPlayer.play(DeviceFileSource(widget.file.path));
    setState(() => _isPlaying = true);
    _audioPlayer.onPlayerComplete.listen((_) {
      if (mounted) setState(() => _isPlaying = false);
    });
  }

  @override
  void dispose() {
    _audioPlayer.stop();
    _audioPlayer.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      backgroundColor: const Color(0xFF0D0002),
      title: Text(widget.title, style: const TextStyle(color: Colors.white, fontFamily: 'monospace', fontSize: 16)),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(Icons.audiotrack, size: 64, color: Color(0xFFFF1744)),
          const SizedBox(height: 16),
          Text(_isPlaying ? 'Playing Audio...' : 'Audio Paused', style: const TextStyle(color: Colors.white70)),
        ],
      ),
      actions: [
        IconButton(
          icon: Icon(_isPlaying ? Icons.pause : Icons.play_arrow, color: Colors.redAccent),
          onPressed: () async {
            if (_isPlaying) {
              await _audioPlayer.pause();
              setState(() => _isPlaying = false);
            } else {
              await _audioPlayer.resume();
              setState(() => _isPlaying = true);
            }
          },
        ),
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Close', style: TextStyle(color: Colors.redAccent)),
        ),
      ],
    );
  }
}
