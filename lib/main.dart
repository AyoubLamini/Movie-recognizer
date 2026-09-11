import 'dart:async';
import 'dart:io';
import 'package:flutter/material.dart';
import 'dart:ui';
import 'package:google_fonts/google_fonts.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter/services.dart';
import 'package:file_picker/file_picker.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:url_launcher/url_launcher.dart';

import 'api_service.dart';
import 'scroll_down_indicator.dart';
import 'auth_service.dart';
import 'watchlist_page.dart';
import 'premium_dialogs.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  try {
    await dotenv.load(fileName: ".env");
  } catch (e) {
    debugPrint("Note: .env file loading failed or not found: $e");
  }
  runApp(const MovieRecognitionApp());
}

class MovieRecognitionApp extends StatelessWidget {
  const MovieRecognitionApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Movie Finder',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(
          seedColor: const Color(0xFF2A52BE),
          brightness: Brightness.light,
        ),
        useMaterial3: true,
        scaffoldBackgroundColor: const Color(0xFFF8FAFC),
        textTheme: GoogleFonts.outfitTextTheme(),
        appBarTheme: const AppBarTheme(
          backgroundColor: Colors.transparent,
          foregroundColor: Colors.white,
          elevation: 0,
        ),
      ),
      home: const SplashPage(),
      routes: {
        '/login': (context) => const SplashPage(),
        '/home': (context) => const MainScaffold(),
        '/movie-result': (context) => const MovieResultPage(),
      },
    );
  }
}

/// Bottom navigation shell hosting the Recognition and Watchlist tabs.
class MainScaffold extends StatefulWidget {
  const MainScaffold({super.key});

  @override
  State<MainScaffold> createState() => _MainScaffoldState();
}

class _MainScaffoldState extends State<MainScaffold> {
  int _tabIndex = 0;
  final GlobalKey<WatchlistPageState> _watchlistKey = GlobalKey<WatchlistPageState>();

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: IndexedStack(
        index: _tabIndex,
        children: [
          const HomePage(),
          WatchlistPage(key: _watchlistKey),
        ],
      ),
      bottomNavigationBar: Container(
        decoration: BoxDecoration(
          color: Colors.white,
          boxShadow: [
            BoxShadow(color: Colors.black.withValues(alpha: 0.06), blurRadius: 12, offset: const Offset(0, -2)),
          ],
        ),
        child: SafeArea(
          child: Row(
            children: [
              Expanded(child: _buildNavItem(0, Icons.search_rounded, 'Recognize')),
              Expanded(child: _buildNavItem(1, Icons.bookmark_rounded, 'Watchlist')),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildNavItem(int index, IconData icon, String label) {
    final isSelected = _tabIndex == index;
    final color = isSelected ? const Color(0xFF2A52BE) : const Color(0xFF94A3B8);
    return InkWell(
      onTap: () {
        setState(() => _tabIndex = index);
        if (index == 1) _watchlistKey.currentState?.refresh();
      },
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 10),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, color: color, size: 24),
            const SizedBox(height: 4),
            Text(
              label,
              style: GoogleFonts.outfit(fontSize: 12, fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500, color: color),
            ),
          ],
        ),
      ),
    );
  }
}

/// Reusable background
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
        Positioned.fill(
          child: DecoratedBox(
            decoration: BoxDecoration(color: Colors.black.withValues(alpha: 0.06)),
          ),
        ),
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

class SplashPage extends StatefulWidget {
  const SplashPage({super.key});

  @override
  State<SplashPage> createState() => _SplashPageState();
}

class _SplashPageState extends State<SplashPage> with SingleTickerProviderStateMixin {
  double _scale = 0.8;
  bool _checkingAuth = true;
  bool _signingIn = false;

  @override
  void initState() {
    super.initState();
    Timer(const Duration(milliseconds: 50), () => setState(() => _scale = 1.0));
    _checkAuth();
  }

  Future<void> _checkAuth() async {
    await AuthService.init();
    await Future.delayed(const Duration(milliseconds: 1200));
    if (!mounted) return;
    if (AuthService.token != null) {
      Navigator.pushReplacement(
        context,
        PageRouteBuilder(
          pageBuilder: (context, animation, secondaryAnimation) => const MainScaffold(),
          transitionDuration: Duration.zero,
          reverseTransitionDuration: Duration.zero,
        ),
      );
    } else {
      setState(() => _checkingAuth = false);
    }
  }

  Future<void> _handleSignIn() async {
    setState(() => _signingIn = true);
    final error = await AuthService.signIn();
    if (!mounted) return;
    setState(() => _signingIn = false);

    if (error == null) {
      Navigator.pushReplacement(
        context,
        PageRouteBuilder(
          pageBuilder: (context, animation, secondaryAnimation) => const MainScaffold(),
          transitionDuration: Duration.zero,
          reverseTransitionDuration: Duration.zero,
        ),
      );
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Failed: $error', style: const TextStyle(fontSize: 12)), duration: const Duration(seconds: 5)),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF000080),
      body: SafeArea(
        child: Center(
          child: Padding(
            padding: const EdgeInsets.all(24.0),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TweenAnimationBuilder<double>(
                  tween: Tween(begin: 0.8, end: _scale),
                  duration: const Duration(milliseconds: 700),
                  builder: (context, val, child) => Transform.scale(scale: val, child: child),
                  child: Image.asset(
                    'assets/images/MovieFinder.png',
                    width: 120,
                    height: 120,
                    fit: BoxFit.contain,
                  ),
                ),
                const SizedBox(height: 24),
                const Text(
                  'Movie Finder',
                  style: TextStyle(
                    fontSize: 28,
                    fontWeight: FontWeight.bold,
                    color: Colors.white,
                  ),
                ),
                const SizedBox(height: 8),
                const Text(
                  'AI powered recognition',
                  style: TextStyle(
                    fontSize: 14,
                    fontStyle: FontStyle.italic,
                    color: Colors.white70,
                  ),
                ),
                const SizedBox(height: 48),
                if (_checkingAuth || _signingIn)
                  const CircularProgressIndicator(color: Colors.white)
                else
                  ElevatedButton.icon(
                    onPressed: _handleSignIn,
                    icon: const Icon(Icons.login),
                    label: const Text('Sign in with Google'),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.white,
                      foregroundColor: const Color(0xFF0F172A),
                      elevation: 2,
                      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
                      textStyle: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w600,
                      ),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

void showAppErrorDialog(BuildContext context, String title, String errorMessage) {
  showDialog(
    context: context,
    builder: (ctx) => AlertDialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      title: Row(
        children: [
          const Icon(Icons.error_outline, color: Colors.red, size: 28),
          const SizedBox(width: 10),
          Expanded(child: Text(title, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold))),
        ],
      ),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(errorMessage, style: const TextStyle(fontSize: 14, color: Colors.black87)),
            const SizedBox(height: 16),
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: Colors.grey.shade100,
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: Colors.grey.shade300),
              ),
              child: Row(
                children: [
                  const Icon(Icons.link, size: 16, color: Colors.grey),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Text(
                      'Server: ${ApiService.baseUrl}',
                      style: const TextStyle(fontSize: 12, fontFamily: 'monospace', color: Colors.black54),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () {
            Navigator.of(ctx).pop();
            showServerSettingsDialog(context);
          },
          child: const Text('Server Settings'),
        ),
        ElevatedButton(
          onPressed: () => Navigator.of(ctx).pop(),
          style: ElevatedButton.styleFrom(
            backgroundColor: Colors.indigo.shade600,
            foregroundColor: Colors.white,
          ),
          child: const Text('OK'),
        ),
      ],
    ),
  );
}

void showServerSettingsDialog(BuildContext context, [VoidCallback? onUpdated]) {
  final controller = TextEditingController(text: ApiService.baseUrl);
  String testResult = '';
  bool isTesting = false;
  bool? isSuccess;

  showDialog(
    context: context,
    builder: (ctx) => StatefulBuilder(
      builder: (context, setDialogState) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: const Row(
          children: [
            Icon(Icons.dns_rounded, color: Colors.indigo),
            SizedBox(width: 10),
            Text('Server Connection', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
          ],
        ),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text('Fastify Backend URL:', style: TextStyle(fontSize: 13, color: Colors.black54)),
              const SizedBox(height: 8),
              TextField(
                controller: controller,
                decoration: InputDecoration(
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
                  hintText: dotenv.env['BACKEND_URL'] ?? 'http://10.0.2.2:3005',
                  contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                ),
              ),
              const SizedBox(height: 12),
              Wrap(
                spacing: 8,
                runSpacing: 6,
                children: [
                  ActionChip(
                    label: const Text('Load from .env', style: TextStyle(fontSize: 11)),
                    onPressed: () {
                      if (dotenv.env['BACKEND_URL'] != null) {
                        setDialogState(() => controller.text = dotenv.env['BACKEND_URL']!);
                      }
                    },
                  ),
                  ActionChip(
                    label: const Text('10.0.2.2:3005 (Emulator)', style: TextStyle(fontSize: 11)),
                    onPressed: () {
                      setDialogState(() => controller.text = 'http://10.0.2.2:3005');
                    },
                  ),
                ],
              ),
              const SizedBox(height: 16),
              SizedBox(
                width: double.infinity,
                child: OutlinedButton.icon(
                  icon: isTesting
                      ? const SizedBox(width: 14, height: 14, child: CircularProgressIndicator(strokeWidth: 2))
                      : const Icon(Icons.network_ping, size: 18),
                  label: const Text('Ping / Test Health Check'),
                  onPressed: isTesting
                      ? null
                      : () async {
                          setDialogState(() {
                            isTesting = true;
                            testResult = 'Testing connection...';
                            isSuccess = null;
                          });
                          ApiService.customBaseUrl = controller.text.trim();
                          final res = await ApiService.testHealth();
                          setDialogState(() {
                            isTesting = false;
                            isSuccess = res['ok'] == true;
                            testResult = res['message'] ?? (res['ok'] ? 'Connected!' : 'Failed');
                          });
                        },
                ),
              ),
              if (testResult.isNotEmpty) ...[
                const SizedBox(height: 10),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: isSuccess == true
                        ? Colors.green.shade50
                        : (isSuccess == false ? Colors.red.shade50 : Colors.grey.shade100),
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(
                      color: isSuccess == true
                          ? Colors.green.shade300
                          : (isSuccess == false ? Colors.red.shade300 : Colors.grey.shade300),
                    ),
                  ),
                  child: Text(
                    testResult,
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w500,
                      color: isSuccess == true
                          ? Colors.green.shade900
                          : (isSuccess == false ? Colors.red.shade900 : Colors.black87),
                    ),
                  ),
                ),
              ],
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () {
              ApiService.customBaseUrl = controller.text.trim();
              Navigator.of(ctx).pop();
              if (onUpdated != null) onUpdated();
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.indigo.shade600,
              foregroundColor: Colors.white,
            ),
            child: const Text('Save & Apply'),
          ),
        ],
      ),
    ),
  );
}

class HomePage extends StatefulWidget {
  const HomePage({super.key});

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  int _selectedIndex = 0; // 0: Text, 1: Image, 2: Video
  
  final TextEditingController _textController = TextEditingController();
  PlatformFile? _file;
  double _progress = 0;
  bool _isUploading = false;
  bool _isProcessing = false;
  
  bool? _isConnected;
  String _statusText = 'Checking backend...';
  int? _credits;
  
  bool _isMovieText = true;
  Timer? _textTimer;

  @override
  void initState() {
    super.initState();
    _checkServer();
    _fetchCredits();
    
    _textTimer = Timer.periodic(const Duration(seconds: 4), (timer) {
      if (mounted) {
        setState(() {
          _isMovieText = !_isMovieText;
        });
      }
    });
  }

  Future<void> _fetchCredits() async {
    try {
      final user = await ApiService.fetchMe();
      if (mounted) {
        setState(() {
          _credits = user['credits'];
        });
      }
    } catch (e) {
      debugPrint('Failed to fetch credits: $e');
    }
  }
  
  @override
  void dispose() {
    _textTimer?.cancel();
    _textController.dispose();
    super.dispose();
  }

  Future<void> _checkServer() async {
    if (!mounted) return;
    setState(() {
      _statusText = 'Checking backend...';
    });

    final res = await ApiService.testHealth();
    if (!mounted) return;

    setState(() {
      _isConnected = res['ok'] == true;
      if (_isConnected == true) {
        _statusText = 'Connected (${res['latency']}ms)';
      } else {
        _statusText = 'Disconnected - Tap to check';
      }
    });
  }

  Future<void> _pickFile(FileType type, int maxBytes) async {
    final messenger = ScaffoldMessenger.of(context);
    final result = await FilePicker.platform.pickFiles(
      type: type,
      allowMultiple: false,
      withData: false,
    );
    if (result == null || result.files.isEmpty) return;
    final file = result.files.single;
    
    if (maxBytes > 0 && file.size > maxBytes) {
      messenger.showSnackBar(SnackBar(content: Text('File too large. Max size is ${maxBytes / (1024 * 1024)}MB.')));
      return;
    }
    
    setState(() {
      _isUploading = true;
      _progress = 0;
    });
    
    final timer = Timer.periodic(const Duration(milliseconds: 60), (t) {
      setState(() {
        _progress = (_progress + 0.2).clamp(0, 1);
      });
      if (_progress >= 1) {
        t.cancel();
        setState(() {
          _isUploading = false;
          _file = file;
        });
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

  void _handleError(String title, Object e) {
    if (!mounted) return;
    setState(() => _isProcessing = false);
    final errorMsg = '$e';
    
    // Intercept 401 Unauthorized errors (e.g., token expired or deleted user)
    if (errorMsg.contains('Unauthorized')) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Session expired. Please sign in again.')),
      );
      AuthService.signOut().then((_) {
        if (mounted) Navigator.pushReplacementNamed(context, '/login');
      });
      return;
    }
    
    showAppErrorDialog(context, title, errorMsg.replaceAll('Exception: ', ''));
  }

  Future<void> _processRequest() async {
    final navigator = Navigator.of(context);
    final messenger = ScaffoldMessenger.of(context);

    if (_selectedIndex == 0) {
      final text = _textController.text.trim();
      if (text.isEmpty) {
        messenger.showSnackBar(const SnackBar(content: Text('Please enter a description.')));
        return;
      }
      setState(() => _isProcessing = true);
      try {
        final result = await ApiService.recognizeText(text);
        _fetchCredits();
        if (!mounted) return;
        setState(() => _isProcessing = false);
        navigator.pushNamed('/movie-result', arguments: {
          'result': result,
          'movieDetails': result.movie,
          'movieName': result.match.movieName,
          'releaseYear': result.match.releaseYear,
          'matchConfidence': result.match.confidence,
          'description': text,
          'analyzeTime': result.analyzeTime,
          'type': 'text',
        });
      } catch (e) {
        _handleError('Movie Search Failed', e);
      }
    } else if (_selectedIndex == 1) {
      if (_file == null) return;
      setState(() => _isProcessing = true);
      try {
        final result = await ApiService.recognizeImage(
          filePath: _file!.path,
          bytes: _file!.bytes,
          filename: _file!.name,
        );
        _fetchCredits();
        if (!mounted) return;
        setState(() => _isProcessing = false);
        navigator.pushNamed('/movie-result', arguments: {
          'result': result,
          'movieDetails': result.movie,
          'movieName': result.match.movieName,
          'releaseYear': result.match.releaseYear,
          'matchConfidence': result.match.confidence,
          'description': '',
          'analyzeTime': result.analyzeTime,
          'type': 'image',
        });
      } catch (e) {
        _handleError('Image Recognition Failed', e);
      }
    } else if (_selectedIndex == 2) {
      if (_file == null) return;
      setState(() => _isProcessing = true);
      try {
        final result = await ApiService.recognizeVideo(
          filePath: _file!.path,
          bytes: _file!.bytes,
          filename: _file!.name,
        );
        _fetchCredits();
        if (!mounted) return;
        setState(() => _isProcessing = false);
        navigator.pushNamed('/movie-result', arguments: {
          'result': result,
          'movieDetails': result.movie,
          'movieName': result.match.movieName,
          'releaseYear': result.match.releaseYear,
          'matchConfidence': result.match.confidence,
          'description': 'Video analysis: ${_file!.name}',
          'analyzeTime': result.analyzeTime,
          'type': 'video',
        });
      } catch (e) {
        _handleError('Video Recognition Failed', e);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      resizeToAvoidBottomInset: true,
      extendBodyBehindAppBar: true,
      appBar: AppBar(
        title: Text('Movie Finder', style: GoogleFonts.outfit(fontWeight: FontWeight.w700, color: Colors.white, fontSize: 20)),
        centerTitle: true,
        leadingWidth: 92,
        leading: _credits != null
            ? Padding(
                padding: const EdgeInsets.only(left: 16),
                child: Center(
                  child: InkWell(
                    borderRadius: BorderRadius.circular(20),
                    onTap: () => showGetCreditsSheet(context),
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                      decoration: BoxDecoration(
                        color: const Color(0xFF87CEEB).withValues(alpha: 0.9), // Sky Blue solid
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(color: Colors.white.withValues(alpha: 0.4), width: 1),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Icon(Icons.bolt_rounded, color: Color(0xFF000080), size: 15),
                          const SizedBox(width: 5),
                          Text(
                            '$_credits',
                            style: GoogleFonts.outfit(fontWeight: FontWeight.w700, color: const Color(0xFF000080), fontSize: 14),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              )
            : null,
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 16),
            child: Center(
              child: IconButton(
                padding: EdgeInsets.zero,
                constraints: const BoxConstraints(),
                tooltip: 'Sign Out',
                icon: const Icon(Icons.logout, color: Colors.white, size: 22),
                onPressed: () async {
                  await AuthService.signOut();
                  if (context.mounted) {
                    Navigator.pushReplacementNamed(context, '/login');
                  }
                },
              ),
            ),
          ),
        ],
      ),
      body: Stack(
        children: [
          // Top Navy Blue background with startup curtain animation
          TweenAnimationBuilder<double>(
            tween: Tween<double>(begin: 1.0, end: 0.45),
            duration: const Duration(milliseconds: 1000),
            curve: Curves.easeInOutCubic,
            builder: (context, value, child) {
              return Positioned(
                top: 0,
                left: 0,
                right: 0,
                height: MediaQuery.of(context).size.height * value,
                child: child!,
              );
            },
            child: Container(color: const Color(0xFF000080)),
          ),
          SafeArea(
            child: Column(
              children: [
                if (_isConnected == false)
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.symmetric(vertical: 8),
                    color: Colors.redAccent,
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        const Icon(Icons.error_outline, size: 16, color: Colors.white),
                        const SizedBox(width: 8),
                        Text(
                          'Server: $_statusText',
                          style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: Colors.white),
                        ),
                      ],
                    ),
                  ),
                Expanded(
                  child: SingleChildScrollView(
                    child: Center(
                      child: ConstrainedBox(
                        constraints: const BoxConstraints(maxWidth: 600),
                        child: Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 24.0, vertical: 24.0),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.center,
                            children: [
                              Row(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  Text(
                                    'Find any ',
                                    style: GoogleFonts.outfit(
                                      fontSize: 36,
                                      fontWeight: FontWeight.w800,
                                      color: Colors.white,
                                      letterSpacing: -0.5,
                                    ),
                                  ),
                                  Stack(
                                    alignment: Alignment.centerLeft,
                                    children: [
                                      // Invisible text to lock the layout width to the longest word
                                      Opacity(
                                        opacity: 0,
                                        child: Text(
                                          'series.',
                                          style: GoogleFonts.outfit(
                                            fontSize: 36,
                                            fontWeight: FontWeight.w800,
                                            letterSpacing: -0.5,
                                          ),
                                        ),
                                      ),
                                      Opacity(
                                        opacity: 0,
                                        child: Text(
                                          'movie.',
                                          style: GoogleFonts.outfit(
                                            fontSize: 36,
                                            fontWeight: FontWeight.w800,
                                            letterSpacing: -0.5,
                                          ),
                                        ),
                                      ),
                                      AnimatedSwitcher(
                                        duration: const Duration(milliseconds: 600),
                                        switchInCurve: Curves.easeOutCubic,
                                        switchOutCurve: Curves.easeInCubic,
                                        layoutBuilder: (Widget? currentChild, List<Widget> previousChildren) {
                                          return Stack(
                                            alignment: Alignment.centerLeft,
                                            children: <Widget>[
                                              ...previousChildren,
                                              if (currentChild != null) currentChild,
                                            ],
                                          );
                                        },
                                        transitionBuilder: (Widget child, Animation<double> animation) {
                                          return FadeTransition(
                                            opacity: animation,
                                            child: SlideTransition(
                                              position: Tween<Offset>(
                                                begin: const Offset(0.0, 0.4),
                                                end: Offset.zero,
                                              ).animate(animation),
                                              child: child,
                                            ),
                                          );
                                        },
                                        child: Text(
                                          _isMovieText ? 'movie.' : 'series.',
                                          key: ValueKey<bool>(_isMovieText),
                                          style: GoogleFonts.outfit(
                                            fontSize: 36,
                                            fontWeight: FontWeight.w800,
                                            color: Colors.white,
                                            letterSpacing: -0.5,
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                ],
                              ),
                              const SizedBox(height: 12),
                              Text(
                                'Describe it, show us a scene, or upload a short clip.',
                                textAlign: TextAlign.center,
                                style: GoogleFonts.outfit(
                                  fontSize: 16,
                                  color: Colors.white70,
                                  height: 1.5,
                                ),
                              ),
                              const SizedBox(height: 32),
                              _buildSegmentedControl(),
                              const SizedBox(height: 24),
                              AnimatedSwitcher(
                                duration: const Duration(milliseconds: 200),
                                child: _buildInputArea(),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  bool _hasEnoughCredits(int index) {
    int requiredCredits = index == 0 ? 2 : (index == 1 ? 5 : 15);
    return _credits != null && _credits! >= requiredCredits;
  }

  Widget _buildSegmentedControl() {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: const Color(0xFFE2E8F0)),
      ),
      padding: const EdgeInsets.all(4),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceEvenly,
        children: [
          _buildSegment(0, 'Text', Icons.text_fields),
          _buildSegment(1, 'Image', Icons.image_outlined),
          _buildSegment(2, 'Video', Icons.videocam_outlined),
        ],
      ),
    );
  }

  Widget _buildSegment(int index, String label, IconData icon) {
    final isSelected = _selectedIndex == index;
    return Expanded(
      child: GestureDetector(
      onTap: () {
        if (_isProcessing || _isUploading) return;
        setState(() {
          _selectedIndex = index;
          _file = null;
        });
      },
      behavior: HitTestBehavior.opaque,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 150),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        decoration: BoxDecoration(
          color: isSelected ? const Color(0xFFF1F5F9) : Colors.transparent,
          borderRadius: BorderRadius.circular(8),
        ),
        child: Row(
          children: [
            Icon(
              icon,
              size: 18,
              color: isSelected ? const Color(0xFF0F172A) : const Color(0xFF64748B),
            ),
            const SizedBox(width: 8),
            Text(
              label,
              style: GoogleFonts.outfit(
                fontSize: 14,
                fontWeight: isSelected ? FontWeight.w600 : FontWeight.w500,
                color: isSelected ? const Color(0xFF0F172A) : const Color(0xFF64748B),
              ),
            ),
          ],
        ),
      ),
    ),
    );
  }

  Widget _buildInputArea() {
    if (_selectedIndex == 0) {
      return _buildTextMode();
    } else if (_selectedIndex == 1) {
      return _buildFileMode(FileType.image, 'Select an image', 0, Icons.image);
    } else {
      return _buildFileMode(FileType.video, 'Select a video (max 50MB)', 50 * 1024 * 1024, Icons.movie_filter);
    }
  }

  Widget _buildTextMode() {
    bool enabled = _hasEnoughCredits(0);
    return Column(
      key: const ValueKey(0),
      children: [
        Stack(
          children: [
            Container(
              height: 230,
              decoration: BoxDecoration(
                color: enabled ? Colors.white : const Color(0xFFF1F5F9),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: const Color(0xFFE2E8F0)),
              ),
              child: TextField(
                enabled: enabled,
                controller: _textController,
                maxLines: null,
                expands: true,
                maxLength: 300,
                style: GoogleFonts.outfit(fontSize: 16, height: 1.5, color: const Color(0xFF0F172A)),
                decoration: InputDecoration(
                  border: InputBorder.none,
                  contentPadding: const EdgeInsets.only(left: 20, top: 20, right: 48, bottom: 20),
                  hintText: 'e.g. A group of friends discover an abandoned film reel that brings a terrifying entity to life...',
                  hintStyle: GoogleFonts.outfit(
                    color: const Color(0xFF94A3B8),
                    fontSize: 16,
                  ),
                  // Built-in counter is replaced below so the clear button doesn't shift its position.
                  counterText: '',
                ),
              ),
            ),
            Positioned(
              top: 8,
              right: 8,
              child: ValueListenableBuilder<TextEditingValue>(
                valueListenable: _textController,
                builder: (context, value, child) {
                  if (value.text.isEmpty) return const SizedBox.shrink();
                  return IconButton(
                    icon: const Icon(Icons.close, size: 20, color: Color(0xFF94A3B8)),
                    onPressed: () => _textController.clear(),
                    splashRadius: 20,
                  );
                },
              ),
            ),
            Positioned(
              bottom: 8,
              right: 20,
              child: ValueListenableBuilder<TextEditingValue>(
                valueListenable: _textController,
                builder: (context, value, child) {
                  return Text(
                    '${value.text.length}/300',
                    style: GoogleFonts.outfit(fontSize: 12, color: const Color(0xFF94A3B8)),
                  );
                },
              ),
            ),
          ],
        ),
        const SizedBox(height: 24),
        _buildPrimaryButton('Find Movie', Icons.search),
      ],
    );
  }

  Widget _buildFileMode(FileType type, String title, int maxBytes, IconData icon) {
    bool enabled = _hasEnoughCredits(type == FileType.image ? 1 : 2);
    return Column(
      key: ValueKey(type == FileType.image ? 1 : 2),
      children: [
        if (_file == null)
          GestureDetector(
            onTap: enabled ? () => _pickFile(type, maxBytes) : null,
            child: Container(
              height: 230,
              alignment: Alignment.center,
              width: double.infinity,
              padding: const EdgeInsets.symmetric(vertical: 24, horizontal: 24),
              decoration: BoxDecoration(
                color: enabled ? Colors.white : const Color(0xFFF1F5F9),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: const Color(0xFFE2E8F0)),
              ),
              child: Column(
                children: [
                  Container(
                    padding: const EdgeInsets.all(16),
                    decoration: const BoxDecoration(
                      color: Color(0xFFF1F5F9),
                      shape: BoxShape.circle,
                    ),
                    child: Icon(icon, size: 36, color: const Color(0xFF64748B)),
                  ),
                  const SizedBox(height: 16),
                  Text(
                    title,
                    style: GoogleFonts.outfit(fontSize: 16, fontWeight: FontWeight.w600, color: const Color(0xFF0F172A)),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'Tap to browse',
                    style: GoogleFonts.outfit(fontSize: 14, color: const Color(0xFF64748B)),
                  ),
                ],
              ),
            ),
          )
        else
          Container(
            height: 230,
            alignment: Alignment.center,
            width: double.infinity,
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: const Color(0xFFE2E8F0)),
            ),
            child: Row(
              children: [
                Container(
                  width: 64,
                  height: 64,
                  decoration: BoxDecoration(
                    color: const Color(0xFFF1F5F9),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: type == FileType.image && _file!.path != null
                      ? ClipRRect(
                          borderRadius: BorderRadius.circular(8),
                          child: Image.file(File(_file!.path!), fit: BoxFit.cover),
                        )
                      : Icon(icon, color: const Color(0xFF64748B), size: 32),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                        mainAxisSize: MainAxisSize.min,
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            _file!.name,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: GoogleFonts.outfit(fontWeight: FontWeight.w600, color: const Color(0xFF0F172A), fontSize: 16),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            '${(_file!.size / (1024 * 1024)).toStringAsFixed(1)} MB',
                            style: GoogleFonts.outfit(fontSize: 13, color: const Color(0xFF64748B)),
                          ),
                        ],
                  ),
                ),
                IconButton(
                  icon: const Icon(Icons.close, color: Color(0xFF94A3B8)),
                  onPressed: _isProcessing ? null : _removeFile,
                ),
              ],
            ),
          ),
        const SizedBox(height: 24),
        if (_isUploading)
          Column(
            children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(4),
                child: LinearProgressIndicator(
                  value: _progress,
                  backgroundColor: const Color(0xFFE2E8F0),
                  valueColor: const AlwaysStoppedAnimation<Color>(Color(0xFF2A52BE)),
                  minHeight: 4,
                ),
              ),
              const SizedBox(height: 24),
            ],
          ),
        _buildPrimaryButton('Analyze ${type == FileType.image ? "Image" : "Video"}', Icons.search),
      ],
    );
  }

  Widget _buildPrimaryButton(String label, IconData icon) {
    int requiredCredits = _selectedIndex == 0 ? 2 : (_selectedIndex == 1 ? 5 : 15);
    bool hasEnough = _credits != null && _credits! >= requiredCredits;
    bool isDisabled = _isProcessing || _isUploading || (_selectedIndex != 0 && _file == null);

    String btnLabel = label;
    if (_credits != null && !hasEnough) {
      btnLabel = 'Need $requiredCredits credits';
    }

    return SizedBox(
      width: double.infinity,
      height: 56,
      child: ElevatedButton(
        onPressed: isDisabled ? null : (hasEnough ? _processRequest : () => showGetCreditsSheet(context)),
        style: ElevatedButton.styleFrom(
          backgroundColor: const Color(0xFF2A52BE), // Cerulean Blue
          foregroundColor: Colors.white,
          disabledBackgroundColor: const Color(0xFFE2E8F0),
          disabledForegroundColor: const Color(0xFF94A3B8),
          elevation: 0,
          padding: EdgeInsets.zero,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        ),
        child: _isProcessing
            ? const SizedBox(
                width: 24,
                height: 24,
                child: CircularProgressIndicator(strokeWidth: 2, valueColor: AlwaysStoppedAnimation<Color>(Colors.white)),
              )
            : Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(icon, size: 20),
                  const SizedBox(width: 8),
                  Text(btnLabel, style: GoogleFonts.outfit(fontSize: 16, fontWeight: FontWeight.w600)),
                ],
              ),
      ),
    );
  }}


class MovieResultPage extends StatefulWidget {
  const MovieResultPage({super.key});

  @override
  State<MovieResultPage> createState() => _MovieResultPageState();
}

class _MovieResultPageState extends State<MovieResultPage> with TickerProviderStateMixin {
  final ScrollController _scrollController = ScrollController();
  bool _isAddingToWatchlist = false;
  bool _addedToWatchlist = false;

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }

  Future<void> _launchUrl(String url) async {
    final uri = Uri.parse(url);
    await launchUrl(uri, mode: LaunchMode.externalApplication);
  }

  Future<void> _addToWatchlist(MovieDetails movie) async {
    if (_isAddingToWatchlist || _addedToWatchlist) return;
    setState(() => _isAddingToWatchlist = true);
    try {
      await ApiService.addToWatchlist(movie);
      if (!mounted) return;
      setState(() {
        _isAddingToWatchlist = false;
        _addedToWatchlist = true;
      });
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: const Row(
            children: [
              Icon(Icons.check_circle, color: Colors.white),
              SizedBox(width: 8),
              Text('Added to watchlist', style: TextStyle(color: Colors.white, fontWeight: FontWeight.w600)),
            ],
          ),
          backgroundColor: const Color(0xFF16A34A),
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          duration: const Duration(seconds: 2),
        ),
      );
    } catch (e) {
      if (!mounted) return;
      setState(() => _isAddingToWatchlist = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Failed to add: ${'$e'.replaceAll('Exception: ', '')}')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final args = ModalRoute.of(context)?.settings.arguments as Map<String, dynamic>?;
    final MovieDetails? movieDetails = args?['movieDetails'] as MovieDetails?;
    final String movieName = (args?['movieName'] as String?)?.trim() ?? movieDetails?.title ?? 'Unknown Movie';
    final String matchConfidence = args?['matchConfidence'] as String? ?? '85%';
    final String analyzeTime = args?['analyzeTime'] as String? ?? '0.0 s';
    final String description = args?['description'] as String? ?? '';
    final String type = args?['type'] as String? ?? 'text';

    return Scaffold(
      backgroundColor: const Color(0xFFF8FAFC),
      appBar: AppBar(
        title: const Text('Result', style: TextStyle(fontWeight: FontWeight.w600)),
        centerTitle: true,
        backgroundColor: Colors.white,
        foregroundColor: const Color(0xFF0F172A),
        elevation: 0,
        surfaceTintColor: Colors.transparent,
      ),
      body: Stack(
        children: [
          movieDetails == null
              ? _buildErrorView(movieName, description, type)
              : _buildMovieView(movieDetails, description, matchConfidence, analyzeTime, type),
          buildScrollDownArrow(
            controller: _scrollController,
            vsync: this,
          ),
        ],
      ),
    );
  }

  Widget _buildErrorView(String movieName, String description, String type) {
    return ScrollConfiguration(
      behavior: ScrollBehavior().copyWith(overscroll: false),
      child: SingleChildScrollView(
      controller: _scrollController,
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 32),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 600),
          child: Column(
            children: [
              Container(
                width: double.infinity,
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: const Color(0xFFE2E8F0)),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.04),
                      blurRadius: 15,
                      offset: const Offset(0, 4),
                    ),
                  ],
                ),
                child: Column(
                  children: [
                    Container(
                      height: 200,
                      decoration: const BoxDecoration(
                        borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
                        color: Color(0xFFEFF6FF),
                      ),
                      child: const Center(
                        child: Icon(Icons.movie_creation_outlined, size: 48, color: Color(0xFF94A3B8)),
                      ),
                    ),
                    Padding(
                      padding: const EdgeInsets.all(24),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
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
                                        Text('Movie name copied', style: TextStyle(color: Colors.white, fontWeight: FontWeight.w600)),
                                      ],
                                    ),
                                    backgroundColor: const Color(0xFF16A34A),
                                    behavior: SnackBarBehavior.floating,
                                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                                    margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                                    duration: const Duration(seconds: 2),
                                  ),
                                );
                              },
                              child: Row(
                                children: [
                                  Expanded(
                                    child: Text(
                                      movieName,
                                      style: const TextStyle(
                                        fontSize: 24,
                                        fontWeight: FontWeight.bold,
                                        color: Color(0xFF0F172A),
                                      ),
                                    ),
                                  ),
                                  const Icon(Icons.copy_rounded, color: Color(0xFF94A3B8), size: 20),
                                ],
                              ),
                            ),
                          ),
                          const SizedBox(height: 12),
                          const Text(
                            'Details not available from movie database.',
                            style: TextStyle(color: Color(0xFF64748B), fontSize: 15),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 24),
              if (type == 'text') _buildDescriptionCard(description),
              const SizedBox(height: 24),
              _buildBackButton(type),
            ],
          ),
        ),
      ),
      ),
    );
  }

  Widget _buildMovieView(MovieDetails movie, String description, String matchConfidence, String analyzeTime, String type) {
    return ScrollConfiguration(
      behavior: ScrollBehavior().copyWith(overscroll: false),
      child: SingleChildScrollView(
      controller: _scrollController,
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 32),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 600),
          child: Column(
            children: [
              _buildAnalysisInfo(matchConfidence, analyzeTime),
              const SizedBox(height: 24),
              Container(
                width: double.infinity,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(20),
                  color: Colors.white,
                  border: Border.all(color: const Color(0xFFE2E8F0)),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.04),
                      blurRadius: 15,
                      offset: const Offset(0, 4),
                    ),
                  ],
                ),
                child: Column(
                  children: [
                    _buildPosterSection(movie),
                    Padding(
                      padding: const EdgeInsets.all(24),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          _buildMovieTitle(movie.title),
                          const SizedBox(height: 8),
                          Text(
                            '${movie.year} • ${movie.displayType} ${movie.displayType == 'Movie' && movie.runtime.isNotEmpty ? '• ${movie.runtime}' : ''}',
                            style: const TextStyle(
                              color: Color(0xFF64748B),
                              fontSize: 15,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                          const SizedBox(height: 16),
                          if (movie.imdbRating.isNotEmpty && movie.imdbRating != 'N/A')
                            _buildImdbRating(movie.imdbRating),
                          const SizedBox(height: 24),
                          _buildActionButtons(movie),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 24),
              _buildMovieDetailsCard(movie),
              const SizedBox(height: 24),
              if (type == 'text') _buildDescriptionCard(description),
              const SizedBox(height: 24),
              _buildBackButton(type),
            ],
          ),
        ),
      ),
      ),
    );
  }

  Widget _buildPosterSection(MovieDetails movie) {
    if (movie.poster.isNotEmpty && movie.poster != 'N/A') {
      return ClipRRect(
        borderRadius: const BorderRadius.vertical(top: Radius.circular(19)),
        child: Image.network(
          movie.poster,
          height: 410,
          width: double.infinity,
          fit: BoxFit.cover,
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
        borderRadius: BorderRadius.vertical(top: Radius.circular(19)),
        color: Color(0xFFEFF6FF),
      ),
      child: const Center(
        child: Icon(Icons.movie_creation_outlined, size: 48, color: Color(0xFF94A3B8)),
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
                  Text('Movie name copied', style: TextStyle(color: Colors.white, fontWeight: FontWeight.w600)),
                ],
              ),
              backgroundColor: const Color(0xFF16A34A),
              behavior: SnackBarBehavior.floating,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
              margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              duration: const Duration(seconds: 2),
            ),
          );
        },
        child: Row(
          children: [
            Expanded(
              child: Text(
                title,
                style: const TextStyle(
                  fontSize: 26,
                  fontWeight: FontWeight.bold,
                  color: Color(0xFF0F172A),
                ),
              ),
            ),
            const Icon(
              Icons.copy_rounded,
              color: Color(0xFF94A3B8),
              size: 20,
            ),
          ],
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
    return Column(
      children: [
        Row(
          children: [
            Expanded(
              child: ElevatedButton(
                onPressed: () => _launchUrl(movie.trailerSearchUrl),
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF2563EB),
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  elevation: 0,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                child: const Text('Watch Trailer', style: TextStyle(fontSize: 15, fontWeight: FontWeight.w600)),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: OutlinedButton(
                onPressed: () => _launchUrl(movie.imdbUrl),
                style: OutlinedButton.styleFrom(
                  foregroundColor: const Color(0xFF0F172A),
                  side: const BorderSide(color: Color(0xFFE2E8F0)),
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                child: const Text('IMDb Page', style: TextStyle(fontSize: 15, fontWeight: FontWeight.w600)),
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        SizedBox(
          width: double.infinity,
          child: OutlinedButton.icon(
            onPressed: _addedToWatchlist ? null : () => _addToWatchlist(movie),
            icon: _isAddingToWatchlist
                ? const SizedBox(
                    width: 16,
                    height: 16,
                    child: CircularProgressIndicator(strokeWidth: 2, valueColor: AlwaysStoppedAnimation<Color>(Color(0xFF2A52BE))),
                  )
                : Icon(_addedToWatchlist ? Icons.bookmark : Icons.bookmark_add_outlined, size: 20),
            label: Text(
              _addedToWatchlist ? 'Added to Watchlist' : 'Add to Watchlist',
              style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600),
            ),
            style: OutlinedButton.styleFrom(
              foregroundColor: const Color(0xFF2A52BE),
              disabledForegroundColor: const Color(0xFF16A34A),
              side: BorderSide(color: _addedToWatchlist ? const Color(0xFF16A34A) : const Color(0xFF2A52BE)),
              padding: const EdgeInsets.symmetric(vertical: 14),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildAnalysisInfo(String matchConfidence, String analyzeTime) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      decoration: BoxDecoration(
        color: const Color(0xFF16A34A).withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: const Color(0xFF16A34A).withValues(alpha: 0.2)),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const Icon(Icons.check_circle_outline, color: Color(0xFF16A34A), size: 20),
          const SizedBox(width: 8),
          Text(
            '$matchConfidence match (Analyzed in $analyzeTime)',
            style: const TextStyle(
              color: Color(0xFF15803D),
              fontSize: 14,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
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
        border: Border.all(color: const Color(0xFFE2E8F0)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.02),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Details',
            style: TextStyle(
              color: Color(0xFF0F172A),
              fontSize: 20,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 16),
          if (movie.genre.isNotEmpty) _buildDetailRow('Genre', movie.genre),
          if (movie.director.isNotEmpty) _buildDetailRow('Director', movie.director),
          if (movie.actors.isNotEmpty) _buildDetailRow('Cast', movie.actors),
          if (movie.plot.isNotEmpty) ...[
            const SizedBox(height: 16),
            const Text(
              'Plot',
              style: TextStyle(
                color: Color(0xFF0F172A),
                fontSize: 15,
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              movie.plot,
              style: const TextStyle(
                color: Color(0xFF64748B),
                fontSize: 15,
                height: 1.6,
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
              style: const TextStyle(
                color: Color(0xFF0F172A),
                fontSize: 15,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
          Expanded(
            child: Text(
              value,
              style: const TextStyle(
                color: Color(0xFF64748B),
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
        border: Border.all(color: const Color(0xFFE2E8F0)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.02),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Your Description',
            style: TextStyle(
              color: Color(0xFF0F172A),
              fontSize: 20,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 16),
          Text(
            description,
            style: const TextStyle(
              color: Color(0xFF64748B),
              fontSize: 15,
              height: 1.6,
              fontStyle: FontStyle.italic,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildBackButton(String type) {
    return SizedBox(
      width: double.infinity,
      height: 56,
      child: OutlinedButton.icon(
        onPressed: () => Navigator.pop(context),
        icon: const Icon(Icons.arrow_back),
        label: Text(type == 'text' ? 'Try Another Description' : 'Back'),
        style: OutlinedButton.styleFrom(
          foregroundColor: const Color(0xFF0F172A),
          side: const BorderSide(color: Color(0xFFE2E8F0)),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
          textStyle: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600),
        ),
      ),
    );
  }
}

