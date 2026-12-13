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
    AlarmItem(title: 'صلاة الظهر', time: '12:00 م', isEnabled: true, requireMath: false),
    AlarmItem(title: 'صلاة العصر', time: '02:40 م', isEnabled: true, requireMath: false),
    AlarmItem(title: 'صلاة المغرب', time: '05:00 م', isEnabled: true, requireMath: false),
    AlarmItem(title: 'صلاة العشاء', time: '06:25 م', isEnabled: true, requireMath: false),
  ];

  final List> _chatMessages = [
    {
      'sender': 'bot',
      'text': 'أهلاً بك! اكتبلي أي ميعاد أو مهمة في يومك (مثلاً: "فكرني بالتمرين الساعة 6") وهضيفها فوراً في جدولك.'
    }
  ];

  final TextEditingController _chatController = TextEditingController();

  void _openMathChallenge(String alarmTitle) {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => Directionality(
          textDirection: TextDirection.rtl,
          child: MathChallengeScreen(alarmTitle: alarmTitle),
        ),
      ),
    );
  }

  void _handleChatSubmit() {
    final text = _chatController.text.trim();
    if (text.isEmpty) return;

    setState(() {
      _chatMessages.add({'sender': 'user', 'text': text});
      _alarms.add(AlarmItem(
        title: text,
        time: 'تذكير يومي',
        isEnabled: true,
        requireMath: text.contains('فجر') || text.contains('مسائل'),
      ));
      _chatMessages.add({
        'sender': 'bot',
        'text': 'تمت إضافة "$text" إلى قائمة المنبهات والتذكيرات بنجاح ✅'
      });
    });
    _chatController.clear();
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
        title: const Text('المنبه الذكي والأذكار'),
        centerTitle: true,
      ),
      body: pages[_currentIndex],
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
      padding: const EdgeInsets.all(12),
      children: [
        Card(
          color: Colors.indigo.shade900,
          child: ListTile(
            leading: const Icon(Icons.calculate, size: 32, color: Colors.amber),
            title: const Text('تجربة منبه الفجر (5 مسائل صعبة)'),
            subtitle: const Text('اضغط هنا لاختبار تحدي إيقاف المنبه الآن'),
            trailing: ElevatedButton(
              onPressed: () => _openMathChallenge('منبه الفجر'),
              child: const Text('تجربة'),
            ),
          ),
        ),
        const SizedBox(height: 12),
        ..._alarms.map((alarm) => Card(
              margin: const EdgeInsets.only(bottom: 8),
              child: ListTile(
                title: Text(alarm.title, style: const TextStyle(fontWeight: FontWeight.bold)),
                subtitle: Text(
                  '${alarm.time} • ${alarm.requireMath ? "يفصل بـ 5 مسائل رياضية" : "تذكير عادي"}',
                ),
                trailing: Switch(
                  value: alarm.isEnabled,
                  onChanged: (val) => setState(() => alarm.isEnabled = val),
                ),
                onTap: () {
                  setState(() => alarm.requireMath = !alarm.requireMath);
                },
              ),
            )),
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
              final isUser = msg['sender'] == 'user';
              return Align(
                alignment: isUser ? Alignment.centerRight : Alignment.centerLeft,
                child: Container(
                  margin: const EdgeInsets.symmetric(vertical: 4),
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: isUser ? Colors.indigo : Colors.grey.shade800,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Text(msg['text']!),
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
                    hintText: 'اكتب مهمتك أو ميعادك هنا...',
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

  void _generateQuestion() {
    final a = _random.nextInt(15) + 11; // 11 to 25
    final b = _random.nextInt(9) + 4;   // 4 to 12
    final c = _random.nextInt(40) + 15; // 15 to 54
    _question = '($a × $b) + $c = ؟';
    _correctAnswer = (a * b) + c;
    _answerController.clear();
  }

  void _checkAnswer() {
    final userAns = int.tryParse(_answerController.text.trim());
    if (userAns == _correctAnswer) {
      setState(() {
        _solvedCount++;
        _feedback = 'إجابة صحيحة! ممتاز';
      });
      if (_solvedCount >= _totalRequired) {
        Navigator.of(context).pop();
      } else {
        _generateQuestion();
      }
    } else {
      setState(() {
        _feedback = 'إجابة خاطئة! ركّز وحاول تاني';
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
                  'المسألة ${_solvedCount + 1} من $_totalRequired لإيقاف المنبه',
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
