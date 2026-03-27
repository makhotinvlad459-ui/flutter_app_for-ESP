import 'dart:io';
import 'package:flutter/material.dart';
import 'package:path_provider/path_provider.dart';

class PhotoGallery extends StatefulWidget {
  const PhotoGallery({super.key});

  @override
  State<PhotoGallery> createState() => _PhotoGalleryState();
}

class _PhotoGalleryState extends State<PhotoGallery> {
  List<File> _photos = [];
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadPhotos();
  }

  Future<void> _loadPhotos() async {
    setState(() => _isLoading = true);
    final directory = await getApplicationDocumentsDirectory();
    final driveBotDir = Directory('${directory.path}/DriveBot');
    if (await driveBotDir.exists()) {
      final files = driveBotDir
          .listSync()
          .where((e) =>
              e is File &&
              (e.path.endsWith('.jpg') || e.path.endsWith('.jpeg')))
          .map((e) => e as File)
          .toList();
      setState(() {
        _photos = files;
        _isLoading = false;
      });
    } else {
      setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Фото'),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: _loadPhotos,
          ),
        ],
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : _photos.isEmpty
              ? const Center(child: Text('Нет сохранённых фото'))
              : GridView.builder(
                  gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: 3,
                    crossAxisSpacing: 4,
                    mainAxisSpacing: 4,
                  ),
                  itemCount: _photos.length,
                  itemBuilder: (context, index) {
                    return GestureDetector(
                      onTap: () => _showFullScreen(_photos[index]),
                      child: Image.file(_photos[index], fit: BoxFit.cover),
                    );
                  },
                ),
    );
  }

  void _showFullScreen(File file) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => FullScreenImage(file: file, onDelete: _loadPhotos),
      ),
    );
  }
}

class FullScreenImage extends StatelessWidget {
  final File file;
  final VoidCallback onDelete;

  const FullScreenImage(
      {super.key, required this.file, required this.onDelete});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        backgroundColor: Colors.black.withOpacity(0.7),
        title: Text(file.path.split('/').last),
        actions: [
          IconButton(
            icon: const Icon(Icons.delete),
            onPressed: () async {
              await file.delete();
              if (context.mounted) {
                Navigator.pop(context);
                onDelete();
              }
            },
          ),
        ],
      ),
      body: Center(
        child: InteractiveViewer(
          child: Image.file(file, fit: BoxFit.contain),
        ),
      ),
    );
  }
}
