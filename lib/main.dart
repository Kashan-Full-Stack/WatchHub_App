import 'package:device_preview/device_preview.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:watchhub/screens/Users/Splash/splash_screen.dart';
import 'package:watchhub/screens/service/auth_provider.dart';
import 'package:watchhub/screens/service/firebase_options.dart';
import 'providers/cart_provider.dart';
import 'providers/wishlist_provider.dart';
import 'providers/watch_provider.dart';
import 'theme/app_theme.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);

  runApp(
    DevicePreview(
      enabled: true,
      builder: (context) => const WatchHubApp(),
    ),
  );
}
class WatchHubApp extends StatefulWidget {
  const WatchHubApp({super.key});

  @override
  State<WatchHubApp> createState() => _WatchHubAppState();
}

class _WatchHubAppState extends State<WatchHubApp> {
  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (_) => AuthProvider()),
        ChangeNotifierProvider(create: (_) => CartProvider()),
        ChangeNotifierProvider(create: (_) => WishlistProvider()),
        ChangeNotifierProvider(create: (_) => WatchProvider()),
      ],
      child: MaterialApp(
        title: 'WatchHub',
        useInheritedMediaQuery: true,
        locale: DevicePreview.locale(context),
        builder: DevicePreview.appBuilder,
        debugShowCheckedModeBanner: false,
        theme: AppTheme.light(),
        home: SplashScreen(),
      ),
    );
  }
}