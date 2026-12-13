import 'dart:math';
import 'package:flutter/material.dart';

void main() => runApp(const SmartAlarmApp());

class SmartAlarmApp extends StatelessWidget {
  const SmartAlarmApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'المنبه الذكي',
      theme: ThemeData(
        useMaterial3: true,
        colorSchemeSeed: Colors.indigo,
        brightness: Brightness.dark,
      ),
      home: const Directionality(
        textDirection: TextDirection.rtl,
        child: HomeScreen(),
      ),
    );
  }
}

class AlarmItem {
  String title;
  String time;
  bool isEnabled;
  bool requireMath;

  AlarmItem({
    required this.title,
    required this.time,
    this.isEnabled = true,
    this.requireMath = false,
  });
}

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  int _currentIndex = 0;

  final List<AlarmItem> _alarms = [
    AlarmItem(title: 'صلاة الفجر', time: '05:10 ص', isEnabled: true, requireMath: true),
    Alarm
