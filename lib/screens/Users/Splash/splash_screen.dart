import 'package:flutter/material.dart';
import '../../../theme/app_theme.dart';
import '../../../login_screen.dart';
import '../Home/home_shell.dart';
import 'package:provider/provider.dart';
import '../../service/auth_provider.dart';

class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<double> _fade;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: Duration(milliseconds: 900),
    );
    _fade = CurvedAnimation(parent: _controller, curve: Curves.easeOut);
    _controller.forward();

    Future.delayed(Duration(milliseconds: 1600), () {
      if (!mounted) return;
      final isAuthed = context.read<AuthProvider>().isAuthenticated;
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(
          builder: (_) => isAuthed ? HomeShell() : LoginScreen(),
        ),
      );
    });
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Container(
        decoration: BoxDecoration(gradient: AppColors.heroGradient),
        child: Center(
          child: FadeTransition(
            opacity: _fade,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  padding: EdgeInsets.all(18),
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    border: Border.all(color: AppColors.gold, width: 1.4),
                  ),
                  child: Icon(Icons.watch, color: AppColors.gold, size: 44),
                ),
                SizedBox(height: 20),
                Text(
                  'WatchHub',
                  style: TextStyle(
                    color: AppColors.ivory,
                    fontSize: 30,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 1.4,
                  ),
                ),
                SizedBox(height: 6),
                Text(
                  'Timeless. Curated. Yours.',
                  style: TextStyle(
                    color: AppColors.goldSoft,
                    fontSize: 13,
                    letterSpacing: 0.8,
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
