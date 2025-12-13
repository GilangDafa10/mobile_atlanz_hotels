import 'package:flutter/material.dart';
import './services/auth_checker.dart'; // Import file baru

void main() {
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Hotel App',
      debugShowCheckedModeBanner: false,
      // UBAH home ke AuthChecker, bukan LoginPage
      home: const AuthChecker(),
    );
  }
}
