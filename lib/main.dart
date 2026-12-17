import 'dart:convert';
import 'dart:math';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

void main() => runApp(const SmartAlarmApp());

class ActiveAlarmInfo {
  final String title;
  final bool requireMath;

  const ActiveAlarmInfo({
    required this.title,
    required this.requireMath,
  });
}

class ChatMessage {
  final String sender;
  final String text;

  const ChatMessage({
    required this.sender,
    required this.text,
  });
}

class AlarmBridge {
  static const MethodChannel _channel = MethodChannel('zienhom/alarm');

  static Future<void> requestPermissions() async {
    try {
      await _channel.invokeMethod('requestPermissions');
    } catch (_) {}
  }

  static Future<void> scheduleAlarm(AlarmItem alarm) async {
    try {
      await _channel.invokeMethod('scheduleAlarm', {
        'id': alarm.id,
        'title': alarm.title,
        'hour': alarm.hour,
        'minute': alarm.minute,
        'requireMath': alarm.requireMath,
      });
    } catch (_) {}
  }

  static Future<void> cancelAlarm(int id) async {
    try {
      await _channel.invokeMethod('cancelAlarm', {'id': id});
    } catch (_) {}
  }

  static Future<void> startAlarmNow({
    required String title,
    required bool requireMath,
  }) async {
    try {
      await _channel.invokeMethod('startAlarmNow', {
        'title': title,
        'requireMath': requireMath,
        'launchUi': false,
      });
    } catch (_) {}
  }

  static Future<void> stopAlarm() async {
    try {
      await _channel.invokeMethod('stopAlarm');
    } catch (_) {}
  }

  static Future<ActiveAlarmInfo?> getActiveAlarm() async {
    try {
      final res = await _channel.invokeMethod('getActiveAlarm');
      if (res is Map) {
        return ActiveAlarmInfo(
          title: res['title']?.toString() ?? 'منبه زينهم',
          requireMath: res['requireMath'] == true,
        );
      }
    } catch (_) {}
    return null;
  }

  static Future<void> saveAlarmsJson(String json) async {
    try {
      await _channel.invokeMethod('saveAlarms', {'json': json});
    } catch (_) {}
  }

  static Future<String?> loadAlarmsJson() async {
    try {
      final res = await _channel.invokeMethod('loadAlarms');
      if (res is String && res.isNotEmpty) return res;
    } catch (_) {}
    return null;
  }

  static void setAlarmTriggeredHandler(
    void Function(String title, bool requireMath) handler,
  ) {
    _channel.setMethodCallHandler((MethodCall call) async {
      if (call.method == 'onAlarmTriggered' && call.arguments is Map) {
        final args = call.arguments as Map;
        final title = args['title']?.toString() ?? 'منبه زينهم';
        final requireMath = args['requireMath'] == true;
        handler(title, requireMath);
      }
    });
  }
}

class SmartAlarmApp extends StatelessWidget {
  const SmartAlarmApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'منبه زينهم',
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
  int id;
  String title;
  int hour;
  int minute;
  bool isEnabled;
  bool requireMath;

  AlarmItem({
    required this.id,
    required this.title,
    required this.hour,
    required this.minute,
    this.isEnabled = true,
    this.requireMath = false,
  });

  String get formattedTime {
    final h12 = hour % 12 == 0 ? 12 : hour % 12;
    final mStr = minute.toString().padLeft(2, '0');
    final period = hour < 12 ? 'ص' : 'م';
    return '${h12.toString().padLeft(2, '0')}:$mStr $period';
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'title': title,
        'hour': hour,
        'minute': minute,
        'isEnabled': isEnabled,
        'requireMath': requireMath,
      };

  static AlarmItem fromMap(Map json) => AlarmItem(
        id: (json['id'] as num?)?.toInt() ?? 1,
        title: json['title']?.toString() ?? 'منبه',
        hour: (json['hour'] as num?)?.toInt() ?? 6,
        minute: (json['minute'] as num?)?.toInt() ?? 0,
        isEnabled: json['isEnabled'] == true,
        requireMath: json['requireMath'] == true,
      );
}

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  int _currentIndex = 0;
  bool _isAlarmScreenOpen = false;

  List<AlarmItem> _alarms = [
    AlarmItem(id: 1, title: 'صلاة الفجر', hour: 5, minute: 10, isEnabled: true, requireMath: true),
    AlarmItem(id: 2, title: 'صلاة الظهر', hour: 12, minute: 0, isEnabled: true, requireMath: false),
    AlarmItem(id: 3, title: 'صلاة العصر', hour: 14, minute: 40, isEnabled: true, requireMath: false),
    AlarmItem(id: 4, title: 'صلاة المغرب', hour: 17, minute: 0, isEnabled: true, requireMath: false),
    AlarmItem(id: 5, title: 'صلاة العشاء', hour: 18, minute: 25, isEnabled: true, requireMath: false),
  ];

  final List<ChatMessage> _chatMessages = [
    const ChatMessage(
      sender: 'bot',
      text: 'أهلاً بك في منبه زينهم! اكتبلي أي ميعاد أو مهمة (مثلاً: "فكرني بالتمرين الساعة 6 مساء") وهضيفها وأظبط صوتها فوراً.',
    ),
  ];

  final TextEditingController _chatController = TextEditingController();

  @override
  void initState() {
    super.initState();
    AlarmBridge.setAlarmTriggeredHandler((title, requireMath) {
      _openAlarmScreen(title: title, requireMath: requireMath, startSound: false);
    });
    _initAlarms();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _checkActiveAlarm();
    });
  }

  @override
  void dispose() {
    _chatController.dispose();
    super.dispose();
  }

  Future<void> _initAlarms() async {
    await AlarmBridge.requestPermissions();
    final saved = await AlarmBridge.loadAlarmsJson();
    if (saved != null) {
      try {
        final decoded = jsonDecode(saved);
        if (decoded is List) {
          final loaded = <AlarmItem>[];
          for (final item in decoded) {
            if (item is Map) {
              loaded.add(AlarmItem.fromMap(item));
            }
          }
          if (mounted && loaded.isNotEmpty) {
            setState(() => _alarms = loaded);
          }
        }
      } catch (_) {}
    }
    await _persistAndSyncAll();
  }

  Future<void> _checkActiveAlarm() async {
    final active = await AlarmBridge.getActiveAlarm();
    if (active != null && mounted) {
      _openAlarmScreen(
        title: active.title,
        requireMath: active.requireMath,
        startSound: false,
      );
    }
  }

  Future<void> _persistAlarms() async {
    final jsonStr = jsonEncode(_alarms.map((a) => a.toJson()).toList());
    await AlarmBridge.saveAlarmsJson(jsonStr);
  }

  Future<void> _syncSingleAlarm(AlarmItem alarm) async {
    if (alarm.isEnabled) {
      await AlarmBridge.scheduleAlarm(alarm);
    } else {
      await AlarmBridge.cancelAlarm(alarm.id);
    }
  }

  Future<void> _persistAndSyncAll() async {
    await _persistAlarms();
    for (final alarm in _alarms) {
      await _syncSingleAlarm(alarm);
    }
  }

  int _nextAlarmId() {
    int maxId = 5;
    for (final a in _alarms) {
      if (a.id > maxId) maxId = a.id;
    }
    return maxId + 1;
  }

  String _formatTimeOfDay(TimeOfDay tod) {
    final h12 = tod.hourOfPeriod == 0 ? 12 : tod.hourOfPeriod;
    final mStr = tod.minute.toString().padLeft(2, '0');
    final period = tod.period == DayPeriod.am ? 'ص' : 'م';
    return '${h12.toString().padLeft(2, '0')}:$mStr $period';
  }

  Future<void> _openAlarmScreen({
    required String title,
    required bool requireMath,
    required bool startSound,
  }) async {
    if (_isAlarmScreenOpen || !mounted) return;
    _isAlarmScreenOpen = true;
    if (startSound) {
      await AlarmBridge.startAlarmNow(title: title, requireMath: requireMath);
    }
    if (!mounted) {
      _isAlarmScreenOpen = false;
      return;
    }
    await Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => Directionality(
          textDirection: TextDirection.rtl,
          child: requireMath
              ? MathChallengeScreen(alarmTitle: title)
              : AlarmRingingScreen(alarmTitle: title),
        ),
      ),
    );
    _isAlarmScreenOpen = false;
  }

  void _showAlarmDialog({AlarmItem? existingAlarm, int? index}) {
    final titleController = TextEditingController(text: existingAlarm?.title ?? '');
    TimeOfDay selectedTod = existingAlarm != null
        ? TimeOfDay(hour: existingAlarm.hour, minute: existingAlarm.minute)
        : TimeOfDay.now();
    bool requireMath = existingAlarm?.requireMath ?? false;

    showDialog(
      context: context,
      builder: (ctx) {
        return StatefulBuilder(
          builder: (context, setDialogState) {
            return Directionality(
              textDirection: TextDirection.rtl,
              child: AlertDialog(
                title: Text(existingAlarm == null ? 'إضافة منبه جديد' : 'تعديل المنبه'),
                content: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    TextField(
                      controller: titleController,
                      decoration: const InputDecoration(
                        labelText: 'اسم المنبه (مثلاً: التمرين، الشغل)',
                        border: OutlineInputBorder(),
                      ),
                    ),
                    const SizedBox(height: 16),
                    ListTile(
                      contentPadding: EdgeInsets.zero,
                      leading: const Icon(Icons.access_time, color: Colors.amber),
                      title: Text(
                        'الوقت: ${_formatTimeOfDay(selectedTod)}',
                        style: const TextStyle(fontSize: 18),
                      ),
                      trailing: TextButton(
                        onPressed: () async {
                          final picked = await showTimePicker(
                            context: context,
                            initialTime: selectedTod,
                          );
                          if (picked != null) {
                            setDialogState(() => selectedTod = picked);
                          }
                        },
                        child: const Text('تغيير الوقت'),
                      ),
                    ),
                    SwitchListTile(
                      contentPadding: EdgeInsets.zero,
                      title: const Text('يفصل بـ 5 مسائل رياضية'),
                      value: requireMath,
                      onChanged: (val) => setDialogState(() => requireMath = val),
                    ),
                  ],
                ),
                actions: [
                  if (existingAlarm != null && index != null)
                    TextButton(
                      onPressed: () async {
                        final idToCancel = existingAlarm.id;
                        setState(() => _alarms.removeAt(index));
                        Navigator.of(ctx).pop();
                        await AlarmBridge.cancelAlarm(idToCancel);
                        await _persistAlarms();
                      },
                      style: TextButton.styleFrom(foregroundColor: Colors.redAccent),
                      child: const Text('حذف'),
                    ),
                  TextButton(
                    onPressed: () => Navigator.of(ctx).pop(),
                    child: const Text('إلغاء'),
                  ),
                  ElevatedButton(
                    onPressed: () async {
                      final title = titleController.text.trim();
                      if (title.isEmpty) return;
                      late AlarmItem savedAlarm;
                      setState(() {
                        if (existingAlarm == null) {
                          savedAlarm = AlarmItem(
                            id: _nextAlarmId(),
                            title: title,
                            hour: selectedTod.hour,
                            minute: selectedTod.minute,
                            isEnabled: true,
                            requireMath: requireMath,
                          );
                          _alarms.add(savedAlarm);
                        } else {
                          existingAlarm.title = title;
                          existingAlarm.hour = selectedTod.hour;
                          existingAlarm.minute = selectedTod.minute;
                          existingAlarm.requireMath = requireMath;
                          savedAlarm = existingAlarm;
                        }
                      });
                      Navigator.of(ctx).pop();
                      await _persistAlarms();
                      await _syncSingleAlarm(savedAlarm);
                    },
                    child: const Text('حفظ'),
                  ),
                ],
              ),
            );
          },
        );
      },
    );
  }

  TimeOfDay _extractTimeFromText(String raw) {
    const arabicDigits = '٠١٢٣٤٥٦٧٨٩';
    final buf = StringBuffer();
    for (final ch in raw.split('')) {
      final idx = arabicDigits.indexOf(ch);
      buf.write(idx >= 0 ? idx.toString() : ch);
    }
    final text = buf.toString();
    final match = RegExp(r'(\d{1,2})(?::(\d{2}))?').firstMatch(text);
    if (match != null) {
      int h = int.tryParse(match.group(1)!) ?? 6;
      int m = int.tryParse(match.group(2) ?? '0') ?? 0;
      if (m > 59) m = 0;
      final isPm = text.contains('م') ||
          text.contains('مساء') ||
          text.contains('ليل') ||
          text.contains('عصر') ||
          text.contains('مغرب') ||
          text.contains('عشاء') ||
          text.contains('بليل');
      final isAm = text.contains('ص') || text.contains('صباح') || text.contains('فجر');
      if (h >= 1 && h <= 12) {
        if (isPm && h < 12) h += 12;
        if (isAm && h == 12) h = 0;
      }
      if (h >= 0 && h <= 23) {
        return TimeOfDay(hour: h, minute: m);
      }
    }
    final now = TimeOfDay.now();
    return TimeOfDay(hour: (now.hour + 1) % 24, minute: now.minute);
  }

  Future<void> _handleChatSubmit() async {
    final text = _chatController.text.trim();
    if (text.isEmpty) return;

    final tod = _extractTimeFromText(text);
    final newAlarm = AlarmItem(
      id: _nextAlarmId(),
      title: text,
      hour: tod.hour,
      minute: tod.minute,
      isEnabled: true,
      requireMath: text.contains('فجر') || text.contains('مسائل'),
    );

    setState(() {
      _chatMessages.add(ChatMessage(sender: 'user', text: text));
      _alarms.add(newAlarm);
      _chatMessages.add(
        ChatMessage(
          sender: 'bot',
          text: 'تمت إضافة "$text" وضبط صوت المنبه الساعة ${newAlarm.formattedTime} ✅',
        ),
      );
    });
    _chatController.clear();
    await _persistAlarms();
    await _syncSingleAlarm(newAlarm);
  }

  @override
  Widget build(BuildContext context) {
    final pages = [
      _buildAlarmsTab(),
      _buildAzkarTab(),
      _buildChatTab(),
    ];

    return Scaffold(
      appBar: AppBar(
        title: const Text('منبه زينهم'),
        centerTitle: true,
      ),
      body: pages[_currentIndex],
      floatingActionButton: _currentIndex == 0
          ? FloatingActionButton(
              onPressed: () => _showAlarmDialog(),
              child: const Icon(Icons.add),
            )
          : null,
      bottomNavigationBar: NavigationBar(
        selectedIndex: _currentIndex,
        onDestinationSelected: (i) => setState(() => _currentIndex = i),
        destinations: const [
          NavigationDestination(icon: Icon(Icons.alarm), label: 'المنبهات'),
          NavigationDestination(icon: Icon(Icons.menu_book), label: 'الأذكار'),
          NavigationDestination(icon: Icon(Icons.chat), label: 'جدول اليوم'),
        ],
      ),
    );
  }

  Widget _buildAlarmsTab() {
    return ListView(
      padding: const EdgeInsets.fromLTRB(12, 12, 12, 80),
      children: [
        Card(
          color: Colors.indigo.shade900,
          child: ListTile(
            leading: const Icon(Icons.volume_up, size: 32, color: Colors.amber),
            title: const Text('تجربة صوت منبه الفجر (5 مسائل)'),
            subtitle: const Text('هيرن فعلاً ومش هيقف غير لما تحل الـ 5 مسائل'),
            trailing: ElevatedButton(
              onPressed: () => _openAlarmScreen(
                title: 'منبه الفجر',
                requireMath: true,
                startSound: true,
              ),
              child: const Text('تجربة'),
            ),
          ),
        ),
        const SizedBox(height: 12),
        ..._alarms.asMap().entries.map((entry) {
          final idx = entry.key;
          final alarm = entry.value;
          return Card(
            margin: const EdgeInsets.only(bottom: 8),
            child: ListTile(
              title: Text(alarm.title, style: const TextStyle(fontWeight: FontWeight.bold)),
              subtitle: Text(
                '${alarm.formattedTime} • ${alarm.requireMath ? "يفصل بـ 5 مسائل رياضية" : "تنبيه بالصوت"}',
              ),
              trailing: Switch(
                value: alarm.isEnabled,
                onChanged: (val) async {
                  setState(() => alarm.isEnabled = val);
                  await _persistAlarms();
                  await _syncSingleAlarm(alarm);
                },
              ),
              onTap: () => _showAlarmDialog(existingAlarm: alarm, index: idx),
            ),
          );
        }),
      ],
    );
  }

  Widget _buildAzkarTab() {
    final azkar = [
      {'title': 'أذكار الصباح', 'body': 'أصبحنا وأصبح الملك لله، والحمد لله، لا إله إلا الله وحده لا شريك له...'},
      {'title': 'أذكار المساء', 'body': 'أمسينا وأمسى الملك لله، والحمد لله، لا إله إلا الله وحده لا شريك له...'},
      {'title': 'دخول المنزل', 'body': 'بسم الله ولجنا، وبسم الله خرجنا، وعلى الله ربنا توكلنا.'},
      {'title': 'الخروج من المنزل', 'body': 'بسم الله، توكلت على الله، ولا حول ولا قوة إلا بالله.'},
      {'title': 'لبس الثوب', 'body': 'الحمد لله الذي كساني هذا (الثوب) ورزقنيه من غير حول مني ولا قوة.'},
      {'title': 'قبل الطعام', 'body': 'بسم الله (فإن نسي في أوله فليقل: بسم الله في أوله وآخره).'},
      {'title': 'بعد الطعام', 'body': 'الحمد لله الذي أطعمني هذا ورزقنيه من غير حول مني ولا قوة.'},
      {'title': 'دخول الخلاء', 'body': '(بسم الله) اللهم إني أعوذ بك من الخبث والخبائث.'},
      {'title': 'الخروج من الخلاء', 'body': 'غفرانك.'},
    ];

    return ListView.builder(
      padding: const EdgeInsets.all(12),
      itemCount: azkar.length,
      itemBuilder: (context, index) {
        return Card(
          margin: const EdgeInsets.only(bottom: 10),
          child: ExpansionTile(
            leading: const Icon(Icons.auto_awesome, color: Colors.amber),
            title: Text(azkar[index]['title']!, style: const TextStyle(fontWeight: FontWeight.bold)),
            children: [
              Padding(
                padding: const EdgeInsets.all(16),
                child: Text(azkar[index]['body']!, style: const TextStyle(fontSize: 16, height: 1.6)),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildChatTab() {
    return Column(
      children: [
        Expanded(
          child: ListView.builder(
            padding: const EdgeInsets.all(12),
            itemCount: _chatMessages.length,
            itemBuilder: (context, index) {
              final msg = _chatMessages[index];
              final isUser = msg.sender == 'user';
              return Align(
                alignment: isUser ? Alignment.centerRight : Alignment.centerLeft,
                child: Container(
                  margin: const EdgeInsets.symmetric(vertical: 4),
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: isUser ? Colors.indigo : Colors.grey.shade800,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Text(msg.text),
                ),
              );
            },
          ),
        ),
        Padding(
          padding: const EdgeInsets.all(8),
          child: Row(
            children: [
              Expanded(
                child: TextField(
                  controller: _chatController,
                  decoration: const InputDecoration(
                    hintText: 'مثلاً: فكرني بالتمرين الساعة 6 مساء',
                    border: OutlineInputBorder(),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              IconButton.filled(
                onPressed: _handleChatSubmit,
                icon: const Icon(Icons.send),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class AlarmRingingScreen extends StatelessWidget {
  final String alarmTitle;
  const AlarmRingingScreen({super.key, required this.alarmTitle});

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: false,
      child: Scaffold(
        backgroundColor: Colors.indigo.shade900,
        body: SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const Icon(Icons.alarm_on, size: 84, color: Colors.amber),
                const SizedBox(height: 20),
                Text(
                  alarmTitle,
                  textAlign: TextAlign.center,
                  style: const TextStyle(fontSize: 30, fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 12),
                const Text(
                  'المنبه يرن الآن',
                  style: TextStyle(fontSize: 20, color: Colors.white70),
                ),
                const SizedBox(height: 48),
                SizedBox(
                  width: double.infinity,
                  height: 58,
                  child: ElevatedButton.icon(
                    style: ElevatedButton.styleFrom(backgroundColor: Colors.redAccent),
                    onPressed: () async {
                      await AlarmBridge.stopAlarm();
                      if (context.mounted) Navigator.of(context).pop();
                    },
                    icon: const Icon(Icons.alarm_off, color: Colors.white),
                    label: const Text(
                      'إيقاف المنبه',
                      style: TextStyle(fontSize: 22, color: Colors.white),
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

class MathChallengeScreen extends StatefulWidget {
  final String alarmTitle;
  const MathChallengeScreen({super.key, required this.alarmTitle});

  @override
  State<MathChallengeScreen> createState() => _MathChallengeScreenState();
}

class _MathChallengeScreenState extends State<MathChallengeScreen> {
  final Random _random = Random();
  final TextEditingController _answerController = TextEditingController();

  int _solvedCount = 0;
  final int _totalRequired = 5;
  late String _question;
  late int _correctAnswer;
  String _feedback = '';

  @override
  void initState() {
    super.initState();
    _generateQuestion();
  }

  @override
  void dispose() {
    _answerController.dispose();
    super.dispose();
  }

  void _generateQuestion() {
    final a = _random.nextInt(15) + 11;
    final b = _random.nextInt(9) + 4;
    final c = _random.nextInt(40) + 15;
    _question = '($a × $b) + $c = ؟';
    _correctAnswer = (a * b) + c;
    _answerController.clear();
  }

  Future<void> _checkAnswer() async {
    final userAns = int.tryParse(_answerController.text.trim());
    if (userAns == _correctAnswer) {
      setState(() {
        _solvedCount++;
        _feedback = 'إجابة صحيحة! ممتاز';
      });
      if (_solvedCount >= _totalRequired) {
        await AlarmBridge.stopAlarm();
        if (mounted) Navigator.of(context).pop();
      } else {
        _generateQuestion();
      }
    } else {
      setState(() {
        _feedback = 'إجابة خاطئة! الصوت مستمر لحد ما تحلها';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: false,
      child: Scaffold(
        backgroundColor: Colors.red.shade900,
        body: SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const Icon(Icons.alarm_on, size: 72, color: Colors.white),
                const SizedBox(height: 16),
                Text(
                  '${widget.alarmTitle} يرن الآن!',
                  style: const TextStyle(fontSize: 26, fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 8),
                Text(
                  'المسألة ${_solvedCount + 1} من $_totalRequired لإيقاف الصوت',
                  style: const TextStyle(fontSize: 18, color: Colors.amber),
                ),
                const SizedBox(height: 32),
                Text(
                  _question,
                  textDirection: TextDirection.ltr,
                  style: const TextStyle(fontSize: 32, fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 24),
                TextField(
                  controller: _answerController,
                  keyboardType: TextInputType.number,
                  textAlign: TextAlign.center,
                  style: const TextStyle(fontSize: 24),
                  decoration: const InputDecoration(
                    filled: true,
                    fillColor: Colors.black26,
                    hintText: 'اكتب الناتج هنا',
                    border: OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: 16),
                if (_feedback.isNotEmpty)
                  Text(_feedback, style: const TextStyle(fontSize: 16, color: Colors.amberAccent)),
                const SizedBox(height: 16),
                SizedBox(
                  width: double.infinity,
                  height: 52,
                  child: ElevatedButton(
                    onPressed: _checkAnswer,
                    child: const Text('تأكيد الإجابة', style: TextStyle(fontSize: 20)),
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
