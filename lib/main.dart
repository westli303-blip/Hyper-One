import 'package:flutter/material.dart';
import 'package:path_provider/path_provider.dart';
import 'package:dio/dio.dart';
import 'package:video_player/video_player.dart';
import 'dart:io';

void main() => runApp(const MyApp());

class MyApp extends StatelessWidget {
  const MyApp({super.key});
  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'ONE',
      theme: ThemeData(useMaterial3: true, colorSchemeSeed: Colors.indigo),
      home: const HomeScreen(),
    );
  }
}

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});
  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final _urlCtrl = TextEditingController();
  final List<String> _files = [];
  double _progress = 0;
  bool _downloading = false;

  Future<void> _loadFiles() async {
    final dir = await getApplicationDocumentsDirectory();
    final sub = Directory('${dir.path}/downloads');
    if (await sub.exists()) {
      final list = sub.listSync().whereType<File>().map((f) => f.path).toList();
      setState(() => _files.addAll(list));
    }
  }

  Future<void> _download() async {
    final url = _urlCtrl.text.trim();
    if (url.isEmpty) return;
    setState(() { _downloading = true; _progress = 0; });
    try {
      final dir = await getApplicationDocumentsDirectory();
      final sub = Directory('${dir.path}/downloads');
      if (!await sub.exists()) await sub.create();
      final name = url.split('/').last.split('?').first;
      final path = '${sub.path}/$name';
      await Dio().download(url, path, onReceiveProgress: (r, t) {
        if (t > 0) setState(() => _progress = r / t);
      });
      setState(() => _files.add(path));
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text('Erro: $e')));
      }
    } finally {
      setState(() => _downloading = false);
    }
  }

  @override
  void initState() {
    super.initState();
    _loadFiles();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('ONE - Downloads')),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            TextField(
              controller: _urlCtrl,
              decoration: const InputDecoration(
                labelText: 'Cole a URL direta do video (.mp4)',
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 12),
            SizedBox(
              width: double.infinity,
              child: FilledButton(
                onPressed: _downloading ? null : _download,
                child: Text(_downloading ? 'Baixando...' : 'Baixar'),
              ),
            ),
            if (_downloading)
              Padding(
                padding: const EdgeInsets.only(top: 12),
                child: LinearProgressIndicator(value: _progress),
              ),
            const SizedBox(height: 16),
            Expanded(
              child: ListView.builder(
                itemCount: _files.length,
                itemBuilder: (c, i) {
                  final f = _files[i];
                  return ListTile(
                    leading: const Icon(Icons.movie),
                    title: Text(f.split('/').last),
                    trailing: const Icon(Icons.play_arrow),
                    onTap: () => Navigator.push(
                      context,
                      MaterialPageRoute(
                          builder: (_) => PlayerScreen(path: f)),
                    ),
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class PlayerScreen extends StatefulWidget {
  final String path;
  const PlayerScreen({super.key, required this.path});
  @override
  State<PlayerScreen> createState() => _PlayerScreenState();
}

class _PlayerScreenState extends State<PlayerScreen> {
  late VideoPlayerController _controller;

  @override
  void initState() {
    super.initState();
    _controller = VideoPlayerController.file(File(widget.path))
      ..initialize().then((_) => setState(() {}));
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(widget.path.split('/').last)),
      body: Center(
        child: _controller.value.isInitialized
            ? Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  AspectRatio(
                    aspectRatio: _controller.value.aspectRatio,
                    child: VideoPlayer(_controller),
                  ),
                  const SizedBox(height: 12),
                  FilledButton.icon(
                    onPressed: () => setState(
                        () => _controller.value.isPlaying
                            ? _controller.pause()
                            : _controller.play()),
                    icon: Icon(_controller.value.isPlaying
                        ? Icons.pause
                        : Icons.play_arrow),
                    label: const Text('Play / Pause'),
                  ),
                ],
              )
            : const CircularProgressIndicator(),
      ),
    );
  }
}
