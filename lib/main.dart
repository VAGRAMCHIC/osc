import 'package:flutter/material.dart';
import 'package:osc/views/home_view.dart';

void main() {
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Осциллограф Client',
      theme: ThemeData.dark(),
      home: HomeView(),
      debugShowCheckedModeBanner: false,
    );
  }
}

