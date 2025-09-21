// lib/main.dart
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  runApp(const MyApp());
}

class MyApp extends StatefulWidget {
  const MyApp({super.key});
  @override
  State<MyApp> createState() => _MyAppState();
}

class _MyAppState extends State<MyApp> with SingleTickerProviderStateMixin {
  // App state
  int _counter = 0;
  bool _isFirstImage = true;
  bool _isDarkMode = false;

  // SharedPreferences instance
  SharedPreferences? _prefs;

  // Animation controller & curve for fade transition
  late final AnimationController _controller;
  late final Animation<double> _curve;

  // Keys for SharedPreferences
  static const String _kCounter = 'counter';
  static const String _kIsFirstImage = 'isFirstImage';
  static const String _kIsDarkMode = 'isDarkMode';

  @override
  void initState() {
    super.initState();

    // Prepare animation controller
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 300),
    );
    _curve = CurvedAnimation(parent: _controller, curve: Curves.easeInOut);

    // Start visible
    _controller.value = 1.0;

    // Load persisted state (non-blocking)
    _loadState();
  }

  // Load saved values from SharedPreferences
  Future<void> _loadState() async {
    final prefs = await SharedPreferences.getInstance();
    setState(() {
      _prefs = prefs;
      _counter = prefs.getInt(_kCounter) ?? 0;
      _isFirstImage = prefs.getBool(_kIsFirstImage) ?? true;
      _isDarkMode = prefs.getBool(_kIsDarkMode) ?? false;
    });
  }

  // Save values to SharedPreferences
  Future<void> _saveState() async {
    final prefs = _prefs ?? await SharedPreferences.getInstance();
    await prefs.setInt(_kCounter, _counter);
    await prefs.setBool(_kIsFirstImage, _isFirstImage);
    await prefs.setBool(_kIsDarkMode, _isDarkMode);
    _prefs = prefs;
  }

  // Increment handler
  void _increment() {
    setState(() => _counter += 1);
    _saveState();
  }

  // Toggle image with fade-out -> swap -> fade-in
  Future<void> _toggleImage() async {
    try {
      await _controller.reverse(); // fade out
    } catch (_) {}
    setState(() => _isFirstImage = !_isFirstImage);
    await _saveState();
    try {
      await _controller.forward(); // fade in
    } catch (_) {}
  }

  // Toggle theme
  void _toggleTheme() {
    setState(() => _isDarkMode = !_isDarkMode);
    _saveState();
  }

  // Reset with confirmation dialog
  Future<void> _confirmReset(BuildContext context) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Confirm reset'),
        content: const Text('This will reset counter, image and theme to initial values. Proceed?'),
        actions: [
          TextButton(onPressed: () => Navigator.of(ctx).pop(false), child: const Text('Cancel')),
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            style: TextButton.styleFrom(foregroundColor: Colors.red),
            child: const Text('Reset'),
          ),
        ],
      ),
    );

    if (confirmed == true) {
      setState(() {
        _counter = 0;
        _isFirstImage = true;
        _isDarkMode = false;
      });

      final prefs = _prefs ?? await SharedPreferences.getInstance();
      await prefs.remove(_kCounter);
      await prefs.remove(_kIsFirstImage);
      await prefs.remove(_kIsDarkMode);
      _prefs = prefs;

      // Optional feedback
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('App reset to initial state.')));
      }
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  String get _imagePath => _isFirstImage ? 'assets/images/img1.png' : 'assets/images/img2.png';

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'CW1 - Counter & Image Toggle',
      theme: ThemeData.light().copyWith(
        useMaterial3: true,
        elevatedButtonTheme: ElevatedButtonThemeData(style: ElevatedButton.styleFrom(minimumSize: const Size(120, 44))),
      ),
      darkTheme: ThemeData.dark().copyWith(useMaterial3: true),
      themeMode: _isDarkMode ? ThemeMode.dark : ThemeMode.light,
      home: Scaffold(
        appBar: AppBar(title: const Text('CW1 – Counter & Image Toggle')),
        body: SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(16.0),
            child: Column(
              children: [
                // Counter section
                Text('Counter', style: Theme.of(context).textTheme.titleLarge),
                const SizedBox(height: 8),
                Text('$_counter', style: Theme.of(context).textTheme.headlineMedium),
                const SizedBox(height: 12),
                ElevatedButton.icon(
                  onPressed: _increment,
                  icon: const Icon(Icons.add),
                  label: const Text('Increment'),
                ),

                const Divider(height: 32),

                // Image display with fade animation
                Text('Image', style: Theme.of(context).textTheme.titleLarge),
                const SizedBox(height: 8),
                SizedBox(
                  height: 240,
                  child: Center(
                    child: FadeTransition(
                      opacity: _curve,
                      child: Image.asset(
                        _imagePath,
                        key: ValueKey(_imagePath),
                        fit: BoxFit.contain,
                      ),
                    ),
                  ),
                ),

                const SizedBox(height: 12),

                // Buttons: toggle image, toggle theme
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    ElevatedButton(onPressed: _toggleImage, child: const Text('Toggle Image')),
                    const SizedBox(width: 12),
                    ElevatedButton(onPressed: _toggleTheme, child: const Text('Toggle Theme')),
                  ],
                ),

                const Spacer(),

                // Reset button (visually distinct)
                SizedBox(
                  width: double.infinity,
                  child: OutlinedButton(
                    onPressed: () => _confirmReset(context),
                    style: OutlinedButton.styleFrom(
                      side: const BorderSide(color: Colors.red),
                      foregroundColor: Colors.red,
                      padding: const EdgeInsets.symmetric(vertical: 14),
                    ),
                    child: const Text('Reset (confirm)'),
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
