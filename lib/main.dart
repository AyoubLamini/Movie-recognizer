// Clean single-file Flutter app for Movie Recognition UI
import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:file_picker/file_picker.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';



import 'findByChat.dart';
import 'find_by_image.dart';
import 'find_by_video.dart';
import 'omdb_service.dart';
import 'package:url_launcher/url_launcher.dart';
import 'scroll_down_indicator.dart';
import 'find_by_whole_video.dart';

void main() async {
  await dotenv.load(fileName: ".env");
  runApp(const MovieRecognitionApp());
}

class MovieRecognitionApp extends StatelessWidget {
  const MovieRecognitionApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Movie Recognition',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(
          seedColor: Colors.indigo,
          brightness: Brightness.light,
        ),
        useMaterial3: true,
        scaffoldBackgroundColor: const Color(0xFFF8F9FA),
        appBarTheme: const AppBarTheme(
          backgroundColor: Colors.white,
          foregroundColor: Colors.black87,
          elevation: 0,
          surfaceTintColor: Colors.transparent,
        ),
      ),
      home: const SplashPage(),
      routes: {
        '/home': (context) => const HomePage(),
        '/image': (context) => const ImageUploadPage(),
        '/video': (context) => const VideoUploadPage(),
        '/describe': (context) => const DescribePage(),
        '/movie-result': (context) => const MovieResultPage(),
      },
    );
  }
}

/// Reusable background using the provided image.
/// It covers the screen (BoxFit.cover) and adds a soft radial wash in the
/// center to hide any embedded text while keeping the pattern visible.
class AppBackground extends StatelessWidget {
  const AppBackground({super.key});

  static const String assetPath = 'assets/images/bg_movie_finder.png';

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
        Positioned.fill(
          child: Image.asset(
            assetPath,
            fit: BoxFit.cover,
            errorBuilder: (context, error, stackTrace) {
              // Fallback gradient if image isn't available yet.
              return Container(
                decoration: const BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [Color(0xFF1E3C72), Color(0xFF2A5298)],
                  ),
                ),
              );
            },
          ),
        ),
        // Global subtle tint to unify foreground contrast
        Positioned.fill(child: DecoratedBox(decoration: BoxDecoration(color: Colors.black.withValues(alpha: 0.06)))),
        // Center wash to obscure any center text in the background image
        Positioned.fill(
          child: DecoratedBox(
            decoration: const BoxDecoration(
              gradient: RadialGradient(
                center: Alignment(0, -0.1),
                radius: 0.85,
                colors: [Colors.white70, Colors.transparent],
                stops: [0.0, 1.0],
              ),
            ),
          ),
        ),
      ],
    );
  }
}
class ImageUploadPage extends StatefulWidget {
  const ImageUploadPage({super.key});

  @override
  State<ImageUploadPage> createState() => _ImageUploadPageState();
}

class _ImageUploadPageState extends State<ImageUploadPage> {
  PlatformFile? _file;
  double _progress = 0;
  bool _isUploading = false;
  bool _isProcessing = false;

  Future<void> _pickImage() async {
    final result = await FilePicker.platform.pickFiles(
      type: FileType.image,
      allowMultiple: false,
      withData: true,
    );
    if (result == null || result.files.isEmpty) return;
    final file = result.files.single;
    // Simulate an upload with progress.
    setState(() {
      _isUploading = true;
      _progress = 0;
    });
    final timer = Timer.periodic(const Duration(milliseconds: 80), (t) {
      setState(() {
        _progress = (_progress + 0.12).clamp(0, 1);
      });
      if (_progress >= 1) {
        t.cancel();
        setState(() {
          _isUploading = false;
          _file = file;
        });
        // 
      ScaffoldMessenger.of(context).showSnackBar(
  SnackBar(
    content: const Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(Icons.check_circle, color: Colors.white),
        SizedBox(width: 8),
        Text(
          'Image uploaded successfully',
          style: TextStyle(color: Colors.white, fontWeight: FontWeight.w600),
        ),
      ],
    ),
    backgroundColor: const Color(0xFF2AA63E),
    behavior: SnackBarBehavior.floating,
    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
    margin: const EdgeInsets.all(16),
    duration: const Duration(seconds: 2),
  ),
);
      }
    });
    // Ensure timer cancels if widget is disposed early.
    // ignore: unused_local_variable
    timer;
  }

  void _removeFile() {
    setState(() {
      _file = null;
      _progress = 0;
      _isUploading = false;
    });
  }

  Future<void> _processImage() async {
    if (_file == null) return;
    
    final navigator = Navigator.of(context);
    final messenger = ScaffoldMessenger.of(context);
    
    setState(() => _isProcessing = true);
    
    try {
      Stopwatch stopwatch = Stopwatch()..start();
      String response;
      
      // Try to use file path first, fallback to bytes for web compatibility
      if (_file!.path != null) {
        response = await GeminiApiService.guessMovieFromImage(_file!.path!);
      } else if (_file!.bytes != null) {
        response = await GeminiApiService.guessMovieFromBytes(_file!.bytes!);
      } else {
        throw Exception('No file path or bytes available');
      }
      
      response = response.trim();
      
      // Parse the response format: "movie name|release year|confidence%"
      List<String> parts = response.split("|");
      if (parts.length >= 3) {
        final movieName = parts[0].trim();
        final releaseYear = parts[1].trim();
        final matchConfidence = parts[2].trim();
        String analyzeTime = '${stopwatch.elapsed.inSeconds}.${(stopwatch.elapsed.inMilliseconds % 1000) ~/ 10} s';

        if (!mounted) return;
        setState(() => _isProcessing = false);
        
        navigator.pushNamed(
          '/movie-result',
          arguments: {
            'movieName': movieName,
            'releaseYear': releaseYear,
            'matchConfidence': matchConfidence,
            'description': '',
            'analyzeTime': analyzeTime,
            'type': 'image'
          },
        );
      } else {
        throw Exception('Invalid response format: $response');
      }
    } catch (e) {
      if (!mounted) return;
      setState(() => _isProcessing = false);
      messenger.showSnackBar(SnackBar(content: Text('Failed to analyze image: $e')));
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        title: const Text('Upload Image'),
      ),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 720),
            child: SingleChildScrollView(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 24.0, vertical: 20.0),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    Container(
                      padding: const EdgeInsets.all(24),
                      decoration: BoxDecoration(
                        color: Colors.indigo.shade50,
                        shape: BoxShape.circle,
                      ),
                      child: Icon(Icons.image, size: 64, color: Colors.indigo.shade600),
                    ),
                    const SizedBox(height: 24),
                    Text(
                      'Select an image to upload',
                      style: TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.w600,
                        color: Colors.grey.shade800,
                      ),
                    ),
                    const SizedBox(height: 32),
                    if (_isUploading)
                      Column(children: [
                        Container(
                          height: 6,
                          margin: const EdgeInsets.symmetric(horizontal: 40),
                          child: ClipRRect(
                            borderRadius: BorderRadius.circular(3),
                            child: LinearProgressIndicator(
                              value: _progress,
                              backgroundColor: Colors.grey.shade200,
                              valueColor: AlwaysStoppedAnimation<Color>(Colors.indigo.shade600),
                            ),
                          ),
                        ),
                        const SizedBox(height: 12),
                        Text(
                          '${(_progress * 100).round()}%',
                          style: TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w500,
                            color: Colors.grey.shade600,
                          ),
                        ),
                        const SizedBox(height: 16),
                      ]),
                    Container(
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(12),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.indigo.withValues(alpha: 0.2),
                            blurRadius: 8,
                            offset: const Offset(0, 4),
                          ),
                        ],
                      ),
                      child: ElevatedButton(
                        onPressed: _isUploading ? null : _pickImage,
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Colors.indigo.shade600,
                          foregroundColor: Colors.white,
                          padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 16),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                          elevation: 0,
                        ),
                        child: const Text(
                          'Choose Image',
                          style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
                        ),
                      ),
                    ),
                    const SizedBox(height: 24),
                    if (_file != null)
                      _ImagePreview(
                        file: _file!, 
                        onRemove: _removeFile, 
                        onFind: _processImage,
                        isProcessing: _isProcessing,
                      ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}


class SplashPage extends StatefulWidget {
  const SplashPage({super.key});

  @override
  State<SplashPage> createState() => _SplashPageState();
}

class _SplashPageState extends State<SplashPage> with SingleTickerProviderStateMixin {
  double _scale = 0.8;

  @override
  void initState() {
    super.initState();
    Timer(const Duration(milliseconds: 50), () => setState(() => _scale = 1.0));
    Timer(const Duration(milliseconds: 2200), () => Navigator.pushReplacementNamed(context, '/home'));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      body: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TweenAnimationBuilder<double>(
              tween: Tween(begin: 0.8, end: _scale),
              duration: const Duration(milliseconds: 700),
              builder: (context, val, child) => Transform.scale(scale: val, child: child),
              child: Container(
                padding: const EdgeInsets.all(24),
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: [Colors.indigo.shade600, Colors.indigo.shade400],
                  ),
                  shape: BoxShape.circle,
                  boxShadow: [
                    BoxShadow(
                      color: Colors.indigo.withValues(alpha: 0.3),
                      blurRadius: 20,
                      offset: const Offset(0, 8),
                    )
                  ],
                ),
                child: const Stack(
                  alignment: Alignment.center,
                  children: [
                    Icon(Icons.movie_filter, size: 64, color: Colors.white),
                    Icon(Icons.search, size: 28, color: Colors.white70),
                    Positioned(
                      bottom: 6,
                      right: 12,
                      child: Icon(Icons.play_circle_fill, size: 24, color: Colors.yellow),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 24),
            Text(
              'Movie Finder',
              style: TextStyle(
                fontSize: 28,
                fontWeight: FontWeight.bold,
                color: Colors.grey.shade800,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              'Powered by AI',
              style: TextStyle(
                fontSize: 14,
                fontStyle: FontStyle.italic,
                color: Colors.grey.shade600,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class HomePage extends StatelessWidget {
  const HomePage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      resizeToAvoidBottomInset: false,
      backgroundColor: Colors.white,
      appBar: AppBar(
        title: const Text('Movie Finder'),
        centerTitle: true,
      ),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 720),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 24.0, vertical: 20.0),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    'Select the type of file to upload',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 22,
                      fontWeight: FontWeight.w600,
                      color: Colors.grey.shade800,
                    ),
                  ),
                  const SizedBox(height: 40),
                  _actionButton(context, Icons.image_outlined, 'Upload Image', () => Navigator.pushNamed(context, '/image')),
                  const SizedBox(height: 16),
                  _actionButton(context, Icons.movie_outlined, 'Upload Video Clip', () => Navigator.pushNamed(context, '/video')),
                  const SizedBox(height: 16),
                  _outlineButton(context, Icons.description_outlined, 'Describe Movie', () => Navigator.pushNamed(context, '/describe')),
                ],
              ),
            ),
          ),
        ),
      ),
      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 16.0),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(height: 1, width: 120, color: Colors.grey.shade300),
              const SizedBox(height: 8),
              Text(
                'Powered by AI',
                style: TextStyle(
                  fontSize: 12,
                  fontStyle: FontStyle.italic,
                  color: Colors.grey.shade600,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _actionButton(BuildContext context, IconData icon, String label, VoidCallback onTap) {
    return Container(
      height: 64,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.08),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: ElevatedButton.icon(
        icon: Icon(icon, size: 28),
        label: Text(label, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w600)),
        style: ElevatedButton.styleFrom(
          backgroundColor: Colors.white,
          foregroundColor: Colors.indigo.shade700,
          elevation: 0,
          padding: const EdgeInsets.symmetric(horizontal: 20),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          side: BorderSide(color: Colors.grey.shade200, width: 1),
        ),
        onPressed: onTap,
      ),
    );
  }

  Widget _outlineButton(BuildContext context, IconData icon, String label, VoidCallback onTap) {
    return Container(
      height: 64,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(16),
        gradient: LinearGradient(
          colors: [Colors.indigo.shade600, Colors.indigo.shade700],
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.indigo.withValues(alpha: 0.3),
            blurRadius: 12,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: ElevatedButton.icon(
        icon: Icon(icon, size: 26, color: Colors.white),
        label: Text(
          label,
          style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w600, color: Colors.white),
        ),
        style: ElevatedButton.styleFrom(
          backgroundColor: Colors.transparent,
          elevation: 0,
          padding: const EdgeInsets.symmetric(horizontal: 20),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        ),
        onPressed: onTap,
      ),
    );
  }
}



class VideoUploadPage extends StatefulWidget {
  const VideoUploadPage({super.key});

  @override
  State<VideoUploadPage> createState() => _VideoUploadPageState();
}

class _VideoUploadPageState extends State<VideoUploadPage> {
  PlatformFile? _file;
  double _progress = 0;
  bool _isUploading = false;
  bool _isProcessing = false;

  Future<void> _pickVideo() async {
    final messenger = ScaffoldMessenger.of(context);
    const maxBytes = 10 * 1024 * 1024; // 10 MB
    final result = await FilePicker.platform.pickFiles(
      type: FileType.video,
      allowMultiple: false,
      withData: true,
    );
    if (result == null || result.files.isEmpty) return;
    final file = result.files.single;
    if (file.size > maxBytes) {
      messenger.showSnackBar(const SnackBar(content: Text('File too large. Please choose a video up to 10MB.')));
      return;
    }
    setState(() {
      _isUploading = true;
      _progress = 0;
    });
    final timer = Timer.periodic(const Duration(milliseconds: 80), (t) {
      setState(() {
        _progress = (_progress + 0.12).clamp(0, 1);
      });
      if (_progress >= 1) {
        t.cancel();
        setState(() {
          _isUploading = false;
          _file = file;
        });
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: const Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(Icons.check_circle, color: Colors.white),
                SizedBox(width: 8),
                Text(
                  'Video uploaded successfully',
                  style: TextStyle(color: Colors.white, fontWeight: FontWeight.w600),
                ),
              ],
            ),
            backgroundColor: Colors.green,
            behavior: SnackBarBehavior.floating,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
            margin: const EdgeInsets.all(16),
            duration: const Duration(seconds: 2),
          ),
        );
      }
    });
    // ignore: unused_local_variable
    timer;
  }

  void _removeFile() {
    setState(() {
      _file = null;
      _progress = 0;
      _isUploading = false;
    });
  }

  Future<void> _processVideo() async {
    if (_file == null) return;
    
    final navigator = Navigator.of(context);
    final messenger = ScaffoldMessenger.of(context);
    
    setState(() => _isProcessing = true);
    
    try {
      Stopwatch stopwatch = Stopwatch()..start();
      String response = "";
      
      // // Try to use file path first, fallback to bytes for web compatibility
      // if (_file!.path != null) {
      //   response = await GeminiVideoApiService.guessMovieFromVideo(_file!.path!);
      // } else if (_file!.bytes != null) {
      //   response = await GeminiVideoApiService.guessMovieFromVideoBytes(_file!.bytes!, _file!.name);
      // } 
      // else {
      //   throw Exception('No file path or bytes available');
      // }

      // From file path
      final info = await GeminiWholeVideoApiService.getVideoInfo(_file!.path!);
      if (info['exists'] && GeminiWholeVideoApiService.isVideoSizeAcceptable(info['size'])) {
        if (_file!.path != null) {
            response = await GeminiWholeVideoApiService.guessMovieFromWholeVideo(_file!.path!);
            } else if (_file!.bytes != null) {
              response = await GeminiWholeVideoApiService.guessMovieFromWholeVideoBytes(_file!.bytes!);
            } 
            else {
              throw Exception('No file path or bytes available');
            }
      }


      
      response = response.trim();
      
      // Parse the response format: "movie name|release year|confidence%"
      List<String> parts = response.split("|");
      if (parts.length >= 3) {
        final movieName = parts[0].trim();
        final releaseYear = parts[1].trim();
        final matchConfidence = parts[2].trim();
        String analyzeTime = '${stopwatch.elapsed.inSeconds}.${(stopwatch.elapsed.inMilliseconds % 1000) ~/ 10} s';

        if (!mounted) return;
        setState(() => _isProcessing = false);
        
        navigator.pushNamed(
          '/movie-result',
          arguments: {
            'movieName': movieName,
            'releaseYear': releaseYear,
            'matchConfidence': matchConfidence,
            'description': 'Video analysis: ${_file!.name}',
            'analyzeTime': analyzeTime,
            'type': 'video'
          },
        );
      } else {
        throw Exception('Invalid response format: $response');
      }
    } catch (e) {
      if (!mounted) return;
      setState(() => _isProcessing = false);
      messenger.showSnackBar(SnackBar(content: Text('Failed to analyze video: $e')));
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        title: const Text('Upload Video'),
      ),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 720),
            child: SingleChildScrollView(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 24.0, vertical: 20.0),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    Container(
                      padding: const EdgeInsets.all(24),
                      decoration: BoxDecoration(
                        color: Colors.indigo.shade50,
                        shape: BoxShape.circle,
                      ),
                      child: Icon(Icons.video_library, size: 64, color: Colors.indigo.shade600),
                    ),
                    const SizedBox(height: 24),
                    Text(
                      'Select a video to upload (max 10MB)',
                      style: TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.w600,
                        color: Colors.grey.shade800,
                      ),
                    ),
                    const SizedBox(height: 32),
                    if (_isUploading)
                      Column(children: [
                        Container(
                          height: 6,
                          margin: const EdgeInsets.symmetric(horizontal: 40),
                          child: ClipRRect(
                            borderRadius: BorderRadius.circular(3),
                            child: LinearProgressIndicator(
                              value: _progress,
                              backgroundColor: Colors.grey.shade200,
                              valueColor: AlwaysStoppedAnimation<Color>(Colors.indigo.shade600),
                            ),
                          ),
                        ),
                        const SizedBox(height: 12),
                        Text(
                          '${(_progress * 100).round()}%',
                          style: TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w500,
                            color: Colors.grey.shade600,
                          ),
                        ),
                        const SizedBox(height: 16),
                      ]),
                    Container(
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(12),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.indigo.withValues(alpha: 0.2),
                            blurRadius: 8,
                            offset: const Offset(0, 4),
                          ),
                        ],
                      ),
                      child: ElevatedButton(
                        onPressed: _isUploading ? null : _pickVideo,
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Colors.indigo.shade600,
                          foregroundColor: Colors.white,
                          padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 16),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                          elevation: 0,
                        ),
                        child: const Text(
                          'Choose Video',
                          style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
                        ),
                      ),
                    ),
                    const SizedBox(height: 24),
                    if (_file != null)
                      _VideoPreview(
                        file: _file!, 
                        onRemove: _removeFile, 
                        onFind: _processVideo,
                        isProcessing: _isProcessing,
                      ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Small image preview with remove and Find Movie actions.
class _ImagePreview extends StatelessWidget {
  final PlatformFile file;
  final VoidCallback onRemove;
  final VoidCallback onFind;
  final bool isProcessing;
  const _ImagePreview({
    required this.file, 
    required this.onRemove, 
    required this.onFind,
    this.isProcessing = false,
  });

  @override
  Widget build(BuildContext context) {
    final bytes = file.bytes;
    return SizedBox(
      width: double.infinity,
      child: Card(
        elevation: 0,
        color: Colors.white.withValues(alpha: 0.85),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        child: Padding(
          padding: const EdgeInsets.all(12.0),
          child: LayoutBuilder(builder: (context, constraints) {
            final compact = constraints.maxWidth < 420;
            if (compact) {
              return Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      if (bytes != null)
                        ClipRRect(
                          borderRadius: BorderRadius.circular(8),
                          child: Image.memory(bytes, width: 96, height: 96, fit: BoxFit.cover),
                        )
                      else
                        const Icon(Icons.image, size: 72, color: Colors.indigo),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Text(
                          file.name,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.end,
                    children: [
                      // add red like color to icon
                      IconButton(
                        onPressed: onRemove,
                        icon: const Icon(Icons.delete_outline, color: Colors.red),
                      ),
                      const SizedBox(width: 8),
                      ElevatedButton(
                        onPressed: isProcessing ? null : onFind,
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Colors.green.shade600,
                          foregroundColor: Colors.white,
                          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                        ),
                        child: isProcessing
                            ? const SizedBox(
                                height: 16,
                                width: 16,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                  valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
                                ),
                              )
                            : const Text('Find Movie'),
                      ),
                    ],
                  ),
                ],
              );
            }
            // Wide layout: row with actions at end.
            return Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                if (bytes != null)
                  ClipRRect(
                    borderRadius: BorderRadius.circular(8),
                    child: Image.memory(bytes, width: 96, height: 96, fit: BoxFit.cover),
                  )
                else
                  const Icon(Icons.image, size: 72, color: Colors.indigo),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    file.name,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                const SizedBox(width: 12),
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    IconButton(onPressed: onRemove, icon: const Icon(Icons.delete_outline)),
                    const SizedBox(width: 6),
                    ElevatedButton(
                      onPressed: isProcessing ? null : onFind,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.green.shade600,
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                      ),
                      child: isProcessing
                          ? const SizedBox(
                              height: 16,
                              width: 16,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
                              ),
                            )
                          : const Text('Find Movie'),
                    ),
                  ],
                ),
              ],
            );
          }),
        ),
      ),
    );
  }
}

/// Video preview with remove and Find Movie actions.
class _VideoPreview extends StatelessWidget {
  final PlatformFile file;
  final VoidCallback onRemove;
  final VoidCallback onFind;
  final bool isProcessing;
  const _VideoPreview({
    required this.file, 
    required this.onRemove, 
    required this.onFind,
    this.isProcessing = false,
  });

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: double.infinity,
      child: Card(
        elevation: 0,
        color: Colors.white.withValues(alpha: 0.85),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        child: Padding(
          padding: const EdgeInsets.all(12.0),
          child: LayoutBuilder(builder: (context, constraints) {
            final compact = constraints.maxWidth < 420;
            if (compact) {
              return Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Container(
                        width: 96,
                        height: 96,
                        decoration: BoxDecoration(
                          color: Colors.indigo.shade50,
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Icon(Icons.video_library, size: 48, color: Colors.indigo.shade600),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              file.name,
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(fontWeight: FontWeight.w500),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              '${(file.size / (1024 * 1024)).toStringAsFixed(1)} MB',
                              style: TextStyle(
                                color: Colors.grey.shade600,
                                fontSize: 12,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.end,
                    children: [
                      IconButton(
                        onPressed: onRemove,
                        icon: const Icon(Icons.delete_outline, color: Colors.red),
                      ),
                      const SizedBox(width: 8),
                      ElevatedButton(
                        onPressed: isProcessing ? null : onFind,
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Colors.green.shade600,
                          foregroundColor: Colors.white,
                          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                        ),
                        child: isProcessing
                            ? const SizedBox(
                                height: 16,
                                width: 16,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                  valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
                                ),
                              )
                            : const Text('Find Movie'),
                      ),
                    ],
                  ),
                ],
              );
            }
            // Wide layout: row with actions at end.
            return Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                Container(
                  width: 96,
                  height: 96,
                  decoration: BoxDecoration(
                    color: Colors.indigo.shade50,
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Icon(Icons.video_library, size: 48, color: Colors.indigo.shade600),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        file.name,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(fontWeight: FontWeight.w500),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        '${(file.size / (1024 * 1024)).toStringAsFixed(1)} MB',
                        style: TextStyle(
                          color: Colors.grey.shade600,
                          fontSize: 12,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 12),
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    IconButton(onPressed: onRemove, icon: const Icon(Icons.delete_outline, color: Colors.red)),
                    const SizedBox(width: 6),
                    ElevatedButton(
                      onPressed: isProcessing ? null : onFind,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.green.shade600,
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                      ),
                      child: isProcessing
                          ? const SizedBox(
                              height: 16,
                              width: 16,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
                              ),
                            )
                          : const Text('Find Movie'),
                    ),
                  ],
                ),
              ],
            );
          }),
        ),
      ),
    );
  }
}

class DescribePage extends StatefulWidget {
  const DescribePage({super.key});

  @override
  State<DescribePage> createState() => _DescribePageState();
}

class _DescribePageState extends State<DescribePage> {
  final TextEditingController _controller = TextEditingController();
  bool _isLoading = false;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        title: const Text('Describe The Movie'),
      ),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Column(children: [
            const SizedBox(height: 20),
            Text(
              'Paste or type a description of the movie and tap Describe.',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w500,
                color: Colors.grey.shade700,
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 24),
            Expanded(
              child: Container(
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: Colors.grey.shade300),
                  color: Colors.grey.shade50,
                ),
                child: TextField(
                  controller: _controller,
                  maxLines: null,
                  expands: true,
                  maxLength: 230,
                  style: const TextStyle(fontSize: 16, height: 1.5),
                  decoration: InputDecoration(
                    border: InputBorder.none,
                    contentPadding: const EdgeInsets.all(20),
                    hintText: 'e.g. A group of friends discover an abandoned film reel that brings a terrifying entity to life...',
                    hintStyle: TextStyle(
                      color: Colors.grey.shade500,
                      fontSize: 16,
                    ),
                  ),
                ),
              ),
            ),
            const SizedBox(height: 20),
            SizedBox(
              width: double.infinity,
              height: 56,
              child: Container(
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(16),
                  gradient: LinearGradient(
                    colors: [Colors.indigo.shade600, Colors.indigo.shade700],
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.indigo.withValues(alpha: 0.3),
                      blurRadius: 12,
                      offset: const Offset(0, 6),
                    ),
                  ],
                ),
                child: ElevatedButton(
                  onPressed: _isLoading ? null : () async {
                      final text = _controller.text.trim();
                      final navigator = Navigator.of(context);
                      final messenger = ScaffoldMessenger.of(context);
                      
                      if (text.isEmpty) {
                        messenger.showSnackBar(const SnackBar(content: Text('Please enter a description.')));
                        return;
                      }
                      
                      setState(() => _isLoading = true);
                      
                      try {
                        Stopwatch stopwatch = Stopwatch()..start();
                        String suggestion = await DeepSeekApiService.getMovieSuggestion(text);
                        suggestion = suggestion.trim();
                      
                        List<String> parts = suggestion.split("|");
                        final movieName = parts[0].trim();
                        final releaseYear = parts[1].trim();
                        final matchConfidence = parts[2].trim();
                        String analyzeTime = '${stopwatch.elapsed.inSeconds}.${(stopwatch.elapsed.inMilliseconds % 1000) ~/ 10} s';

                        if (!mounted) return;
                        setState(() => _isLoading = false);
                        
                        navigator.pushNamed(
                          '/movie-result',
                          arguments: {
                            'movieName': movieName,
                            'releaseYear': releaseYear,
                            'matchConfidence': matchConfidence,
                            'description': text,
                            'analyzeTime': analyzeTime,
                            'type': 'text',

                          },
                        );
                      } catch (e) {
                        if (!mounted) return;
                        setState(() => _isLoading = false);
                        messenger.showSnackBar(const SnackBar(content: Text('Failed to get suggestion')));
                      }
                    },
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.transparent,
                      elevation: 0,
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                    ),
                  child: _isLoading
                      ? const SizedBox(
                          height: 24,
                          width: 24,
                          child: CircularProgressIndicator(
                            strokeWidth: 2.5,
                            valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
                          ),
                        )
                      : const Text(
                          'Describe',
                          style: TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.w600,
                            color: Colors.white,
                          ),
                        ),
                ),
              ),
            ),
          ]),
        ),
      ),
    );
  }
}

class MovieResultPage extends StatefulWidget {
  const MovieResultPage({super.key});

  @override
  State<MovieResultPage> createState() => _MovieResultPageState();
}

class _MovieResultPageState extends State<MovieResultPage> with TickerProviderStateMixin {
  MovieDetails? _movieDetails;
  bool _isLoading = true;
  String? _error;
  final ScrollController _scrollController = ScrollController();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _loadMovieDetails();
    });
  }

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }

  Future<void> _loadMovieDetails() async {
    final args = ModalRoute.of(context)?.settings.arguments as Map<String, dynamic>?;
    final movieName = args?['movieName'] ?? 'Unknown Movie';
    final releaseYear = args?['releaseYear'] ?? 'Unknown Year';
    

    try {
      final details = await OmdbService.getMovieDetails(movieName, releaseYear);
      if (mounted) {
        setState(() {
          _movieDetails = details;
          _isLoading = false;
          if (details == null) {
            _error = 'Movie details not found';
          }
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _error = 'Failed to load movie details';
          _isLoading = false;
        });
      }
    }
  }

  Future<void> _launchUrl(String url) async {
    final uri = Uri.parse(url);
    await launchUrl(uri, mode: LaunchMode.externalApplication);
  }

  @override
  Widget build(BuildContext context) {
    final args = ModalRoute.of(context)?.settings.arguments as Map<String, dynamic>?;
    String tmpMovieName = args?['movieName'] ?? 'Unknown Movie';
    final movieName = tmpMovieName.trim();
    final description = args?['description'] ?? '';
    final matchConfidence = args?['matchConfidence'] ?? '0%';
    final analyzeTime = args?['analyzeTime'] ?? '0.0 s';
    final type = args?['type'] ?? 'Unknown';

    return Scaffold(
      backgroundColor: const Color(0xFFF8F9FA),
      appBar: AppBar(
        title: const Text('Movie Found'),
        backgroundColor: Colors.white,
        foregroundColor: Colors.black87,
      ),
      body: Stack(
        children: [
          _isLoading
              ? Center(
                  child: CircularProgressIndicator(color: Colors.indigo.shade600),
                )
              : _error != null
                  ? _buildErrorView(movieName, description, type)
                  : _buildMovieView(movieName, description, matchConfidence, analyzeTime, type),
          
          // Scroll down indicator
          if (!_isLoading && _error == null)
            buildScrollDownArrow(
              controller: _scrollController,
              vsync: this,
            ),
        ],
      ),
    );
  }

  Widget _buildErrorView(String movieName, String description, String type) {
    return SingleChildScrollView(
      controller: _scrollController,
      padding: const EdgeInsets.all(20),
      child: Column(
        children: [
          // Fallback movie card when API fails
          Container(
            width: double.infinity,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(16),
              color: const Color(0xFF2D2D2D),
            ),
            child: Column(
              children: [
                // Gradient poster placeholder
                Container(
                  height: 200,
                  decoration: const BoxDecoration(
                    borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
                    gradient: LinearGradient(
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                      colors: [
                        Color(0xFFFF6B9D),
                        Color(0xFF4ECDC4),
                      ],
                    ),
                  ),
                  child: const Center(
                    child: Text(
                      'Movie Poster',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 18,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.all(20),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Movie name with copy functionality
                      Tooltip(
                        message: 'Tap to copy',
                        child: InkWell(
                          borderRadius: BorderRadius.circular(8),
                          onTap: () {
                            Clipboard.setData(ClipboardData(text: movieName));
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(
                                content: const Row(
                                  children: [
                                    Icon(Icons.check_circle, color: Colors.white),
                                    SizedBox(width: 8),
                                    Text(
                                      'Movie name copied',
                                      style: TextStyle(color: Colors.white, fontWeight: FontWeight.w600),
                                    ),
                                  ],
                                ),
                                backgroundColor: Colors.green,
                                behavior: SnackBarBehavior.floating,
                                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                                margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                                duration: const Duration(seconds: 2),
                              ),
                            );
                          },
                          child: Container(
                            padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 8),
                            child: Row(
                              children: [
                                Expanded(
                                  child: Text(
                                    movieName,
                                    style: const TextStyle(
                                      fontSize: 24,
                                      fontWeight: FontWeight.bold,
                                      color: Colors.white,
                                    ),
                                  ),
                                ),
                                const Icon(
                                  Icons.copy_rounded,
                                  color: Colors.grey,
                                  size: 20,
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(height: 8),
                      const Text(
                        'Details not available',
                        style: TextStyle(
                          color: Colors.grey,
                          fontSize: 14,
                        ),
                      ),
                      const SizedBox(height: 20),
                      Text(
                        'Error: $_error',
                        style: const TextStyle(
                          color: Colors.red,
                          fontSize: 14,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 24),
          if (type == 'text')
            _buildDescriptionCard(description),
          const SizedBox(height: 24),
          _buildBackButton(type),
        ],
      ),
    );
  }

  Widget _buildMovieView(String originalMovieName, String description, String matchConfidence, String analyzeTime, String type) {
    final movie = _movieDetails!;
    return SingleChildScrollView(
      controller: _scrollController,
      padding: const EdgeInsets.all(20),
      child: Column(
        children: [
          // Main movie card
          Container(
            width: double.infinity,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(20),
              color: Colors.white,
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.08),
                  blurRadius: 20,
                  offset: const Offset(0, 8),
                ),
              ],
            ),
            child: Column(
              children: [
                // Movie poster
                _buildPosterSection(movie),
                
                // Movie details
                Padding(
                  padding: const EdgeInsets.all(20),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Movie name with copy functionality
                      _buildMovieTitle(movie.title),
                      const SizedBox(height: 8),
                      
                      // Year, Type, Runtime
                      Text(
                        '${movie.year} • ${movie.displayType}  ${movie.displayType == 'Movie' ? '•${movie.runtime}' : ''} ',
                        style: TextStyle(
                          color: Colors.grey.shade600,
                          fontSize: 15,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                      const SizedBox(height: 16),
                      
                      // IMDB Rating
                      if (movie.imdbRating != 'N/A') _buildImdbRating(movie.imdbRating),
                      const SizedBox(height: 16),
                      
                      // Action buttons
                      _buildActionButtons(movie),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          
          // Analysis confidence
          _buildAnalysisInfo(matchConfidence, analyzeTime),
          const SizedBox(height: 24),
          
          // Movie details card
          _buildMovieDetailsCard(movie),
          const SizedBox(height: 24),
          
          // Description card
          if (type == 'text')
            _buildDescriptionCard(description),
          const SizedBox(height: 24),
          
          // Back button
          _buildBackButton(type),
        ],
      ),
    );
  }

  Widget _buildPosterSection(MovieDetails movie) {
    if (movie.poster.isNotEmpty && movie.poster != 'N/A') {
      return ClipRRect(
        borderRadius: const BorderRadius.vertical(top: Radius.circular(16)),
        child: Image.network(
          movie.poster,
          // give me perfect aspect ratio for movies/series posters

          height: 410,
          width: 300,
          // fit: BoxFit.cover,
          errorBuilder: (context, error, stackTrace) => _buildPosterPlaceholder(),
        ),
      );
    }
    return _buildPosterPlaceholder();
  }

  Widget _buildPosterPlaceholder() {
    return Container(
      height: 200,
      decoration: const BoxDecoration(
        borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            Color(0xFFFF6B9D),
            Color(0xFF4ECDC4),
          ],
        ),
      ),
      child: const Center(
        child: Text(
          'Movie Poster',
          style: TextStyle(
            color: Colors.white,
            fontSize: 18,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
    );
  }

  Widget _buildMovieTitle(String title) {
    return Tooltip(
      message: 'Tap to copy',
      child: InkWell(
        borderRadius: BorderRadius.circular(8),
        onTap: () {
          Clipboard.setData(ClipboardData(text: title));
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: const Row(
                children: [
                  Icon(Icons.check_circle, color: Colors.white),
                  SizedBox(width: 8),
                  Text(
                    'Movie name copied',
                    style: TextStyle(color: Colors.white, fontWeight: FontWeight.w600),
                  ),
                ],
              ),
              backgroundColor: Colors.green,
              behavior: SnackBarBehavior.floating,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
              margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              duration: const Duration(seconds: 2),
            ),
          );
        },
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 4, horizontal: 8),
          child: Row(
            children: [
              Expanded(
                child: Text(
                  title,
                  style: TextStyle(
                    fontSize: 26,
                    fontWeight: FontWeight.bold,
                    color: Colors.grey.shade800,
                  ),
                ),
              ),
              Icon(
                Icons.copy_rounded,
                color: Colors.grey.shade500,
                size: 20,
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildImdbRating(String rating) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        color: const Color(0xFFF5C518),
        borderRadius: BorderRadius.circular(6),
      ),
      child: Text(
        '$rating IMDb',
        style: const TextStyle(
          color: Colors.black,
          fontWeight: FontWeight.bold,
          fontSize: 14,
        ),
      ),
    );
  }

  Widget _buildActionButtons(MovieDetails movie) {
    return Row(
      children: [
        Expanded(
          child: ElevatedButton(
            onPressed: () => _launchUrl(movie.trailerSearchUrl),
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFF6C5CE7),
              foregroundColor: Colors.white,
              padding: const EdgeInsets.symmetric(vertical: 12),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(8),
              ),
            ),
            child: const Text('Watch Trailer'),
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: ElevatedButton(
            onPressed: () => _launchUrl(movie.imdbUrl),
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFF636E72),
              foregroundColor: Colors.white,
              padding: const EdgeInsets.symmetric(vertical: 12),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(8),
              ),
            ),
            child: const Text('IMDb Page'),
          ),
        ),
      ],
    );
  }

  Widget _buildAnalysisInfo(String matchConfidence, String analyzeTime) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      child: Text(
        'Analyzed in $analyzeTime • $matchConfidence confidence match',
        style: TextStyle(
          color: Colors.grey.shade600,
          fontSize: 14,
          fontWeight: FontWeight.w500,
        ),
        textAlign: TextAlign.center,
      ),
    );
  }

  Widget _buildMovieDetailsCard(MovieDetails movie) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.06),
            blurRadius: 15,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Details',
            style: TextStyle(
              color: Colors.grey.shade800,
              fontSize: 20,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 12),
          if (movie.genre.isNotEmpty) _buildDetailRow('Genre', movie.genre),
          if (movie.director.isNotEmpty) _buildDetailRow('Director', movie.director),
          if (movie.actors.isNotEmpty) _buildDetailRow('Cast', movie.actors),
          if (movie.plot.isNotEmpty) ...[
            const SizedBox(height: 12),
            Text(
              'Plot',
              style: TextStyle(
                color: Colors.grey.shade600,
                fontSize: 15,
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              movie.plot,
              style: TextStyle(
                color: Colors.grey.shade700,
                fontSize: 15,
                height: 1.5,
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildDetailRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 85,
            child: Text(
              label,
              style: TextStyle(
                color: Colors.grey.shade600,
                fontSize: 15,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
          Expanded(
            child: Text(
              value,
              style: TextStyle(
                color: Colors.grey.shade700,
                fontSize: 15,
                height: 1.4,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildDescriptionCard(String description) {
    if (description.isEmpty) return const SizedBox.shrink();
    
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.06),
            blurRadius: 15,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Your Description',
            style: TextStyle(
              color: Colors.grey.shade800,
              fontSize: 20,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 16),
          Text(
            description,
            style: TextStyle(
              color: Colors.grey.shade700,
              fontSize: 15,
              height: 1.5,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildBackButton(String type) {
    return SizedBox(
      width: double.infinity,
      height: 48,
      child: ElevatedButton.icon(
        onPressed: () => Navigator.pop(context),
        icon: const Icon(Icons.arrow_back),
        label: type == 'text' ? const Text('Try Another Description') : const Text('Back    '),
        style: ElevatedButton.styleFrom(
          backgroundColor: const Color(0xFF6C5CE7),
          foregroundColor: Colors.white,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
        ),
      ),
    );
  }
}

