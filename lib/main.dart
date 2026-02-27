import 'package:coffee_app_flutter/providers/cart_provider.dart';
import 'package:coffee_app_flutter/providers/favorite_provider.dart';
import 'package:coffee_app_flutter/screens/auth/auth_wrapper.dart';
import 'package:coffee_app_flutter/screens/cart_screen.dart';
import 'package:coffee_app_flutter/screens/checkout_screen.dart';
import 'package:coffee_app_flutter/screens/favorites_screen.dart';
import 'package:provider/provider.dart';
import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart';
import 'firebase_options.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);

  runApp(
    MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (_) => CartProvider()),
        ChangeNotifierProvider(create: (_) => FavoriteProvider()),
      ],
      child: const MyApp(),
    ),
  );
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    final theme = ThemeData(
      primarySwatch: Colors.orange,
      scaffoldBackgroundColor: const Color(0xFFF9F9F9),
      fontFamily: 'Inter',
    );

    return MaterialApp(
      title: 'Bean & Brew',
      theme: theme,
      debugShowCheckedModeBanner: false,
      // home: const CheckoutScreen(),
      home: const AuthWrapper(),
      routes: {
        '/cart': (context) => const CartScreen(),
        '/favorites': (context) => const FavoritesScreen(),
      },
    );
  }
}
