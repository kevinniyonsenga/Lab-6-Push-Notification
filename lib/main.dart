import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:google_fonts/google_fonts.dart';
import 'firebase_options.dart';

@pragma('vm:entry-point')
Future<void> _firebaseMessagingBackgroundHandler(RemoteMessage message) async {
  await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);
}

final FlutterLocalNotificationsPlugin flutterLocalNotificationsPlugin =
    FlutterLocalNotificationsPlugin();

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);
  FirebaseMessaging.onBackgroundMessage(_firebaseMessagingBackgroundHandler);
  SystemChrome.setSystemUIOverlayStyle(const SystemUiOverlayStyle(
    statusBarColor: Colors.transparent,
    statusBarIconBrightness: Brightness.light,
  ));
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});
  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'FCM Lab',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        brightness: Brightness.dark,
        scaffoldBackgroundColor: const Color(0xFF0D0D14),
        textTheme: GoogleFonts.soraTextTheme(ThemeData.dark().textTheme),
        colorScheme: const ColorScheme.dark(
          primary: Color(0xFF6C5ECF),
          surface: Color(0xFF12122A),
        ),
      ),
      home: const NotificationPage(),
    );
  }
}

class NotificationPage extends StatefulWidget {
  const NotificationPage({super.key});
  @override
  State<NotificationPage> createState() => _NotificationPageState();
}

class _NotificationPageState extends State<NotificationPage>
    with TickerProviderStateMixin {
  String _deviceToken = 'Fetching token...';
  String _lastMessage = 'No notification received yet.';
  String _lastTime = '';
  String _lastType = 'none';
  final List<Map<String, String>> _notificationLog = [];
  int _selectedTab = 0;
  late AnimationController _pulseController;

  @override
  void initState() {
    super.initState();
    _pulseController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 2),
    )..repeat(reverse: true);
    _initNotifications();
  }

  @override
  void dispose() {
    _pulseController.dispose();
    super.dispose();
  }

  Future<void> _initNotifications() async {
    await FirebaseMessaging.instance.requestPermission(
      alert: true,
      badge: true,
      sound: true,
    );

    String? token = await FirebaseMessaging.instance.getToken();
    setState(() => _deviceToken = token ?? 'Token unavailable');
    print('FCM Token: $token');

    const AndroidInitializationSettings androidInit =
        AndroidInitializationSettings('@mipmap/ic_launcher');
    await flutterLocalNotificationsPlugin.initialize(
      const InitializationSettings(android: androidInit),
    );

    FirebaseMessaging.onMessage.listen((RemoteMessage message) {
      final now = TimeOfDay.now().format(context);
      setState(() {
        _lastMessage =
            '${message.notification?.title}: ${message.notification?.body}';
        _lastTime = now;
        _lastType = 'foreground';
        _notificationLog.insert(0, {
          'msg': _lastMessage,
          'time': now,
          'type': 'foreground',
        });
      });
      _showPopup(message);
      _showLocalNotification(message);
    });

    FirebaseMessaging.onMessageOpenedApp.listen((RemoteMessage message) {
      final now = TimeOfDay.now().format(context);
      setState(() {
        _lastMessage =
            '${message.notification?.title}: ${message.notification?.body}';
        _lastTime = now;
        _lastType = 'opened';
        _notificationLog.insert(0, {
          'msg': _lastMessage,
          'time': now,
          'type': 'opened',
        });
      });
    });
  }

  void _showLocalNotification(RemoteMessage message) async {
    await flutterLocalNotificationsPlugin.show(
      0,
      message.notification?.title ?? 'Notification',
      message.notification?.body ?? '',
      const NotificationDetails(
        android: AndroidNotificationDetails(
          'fcm_channel',
          'FCM Notifications',
          importance: Importance.max,
          priority: Priority.high,
          color: Color(0xFF6C5ECF),
        ),
      ),
    );
  }

  void _showPopup(RemoteMessage message) {
    showDialog(
      context: context,
      builder: (_) => Dialog(
        backgroundColor: Colors.transparent,
        child: Container(
          decoration: BoxDecoration(
            color: const Color(0xFF16162A),
            borderRadius: BorderRadius.circular(22),
            border: Border.all(color: const Color(0xFF3A3A5A)),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                decoration: const BoxDecoration(
                  gradient: LinearGradient(
                    colors: [Color(0xFF6C5ECF), Color(0xFF9B8AF0)],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                  borderRadius: BorderRadius.only(
                    topLeft: Radius.circular(22),
                    topRight: Radius.circular(22),
                  ),
                ),
                padding: const EdgeInsets.all(20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      width: 44,
                      height: 44,
                      decoration: BoxDecoration(
                        color: Colors.white24,
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: const Icon(Icons.notifications_rounded,
                          color: Colors.white, size: 24),
                    ),
                    const SizedBox(height: 10),
                    Text(
                      message.notification?.title ?? 'New Notification',
                      style: GoogleFonts.sora(
                        fontSize: 16,
                        fontWeight: FontWeight.w600,
                        color: Colors.white,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      'Firebase Cloud Messaging',
                      style: GoogleFonts.sora(
                        fontSize: 10,
                        color: Colors.white60,
                        letterSpacing: 1,
                      ),
                    ),
                  ],
                ),
              ),
              Padding(
                padding: const EdgeInsets.all(20),
                child: Column(
                  children: [
                    Text(
                      message.notification?.body ?? '',
                      style: GoogleFonts.sora(
                        fontSize: 13,
                        color: const Color(0xFFB0B0CC),
                        height: 1.6,
                      ),
                    ),
                    const SizedBox(height: 16),
                    Row(
                      children: [
                        Expanded(
                          child: TextButton(
                            style: TextButton.styleFrom(
                              backgroundColor: const Color(0xFF1E1E35),
                              shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(12)),
                            ),
                            onPressed: () => Navigator.pop(context),
                            child: Text('Dismiss',
                                style: GoogleFonts.sora(
                                    color: const Color(0xFF555577),
                                    fontSize: 12)),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Container(
                            decoration: BoxDecoration(
                              gradient: const LinearGradient(
                                colors: [Color(0xFF6C5ECF), Color(0xFF9B8AF0)],
                              ),
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: TextButton(
                              onPressed: () => Navigator.pop(context),
                              child: Text('View',
                                  style: GoogleFonts.sora(
                                      color: Colors.white,
                                      fontSize: 12,
                                      fontWeight: FontWeight.w500)),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF0D0D14),
      body: SafeArea(
        child: Column(
          children: [
            _buildHeader(),
            Expanded(
              child: _selectedTab == 0 ? _buildHomeTab() : _buildLogTab(),
            ),
            _buildNavBar(),
          ],
        ),
      ),
    );
  }

  Widget _buildHeader() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(24, 16, 24, 0),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            'FCM LAB',
            style: GoogleFonts.sora(
              fontSize: 10,
              color: const Color(0xFF555577),
              letterSpacing: 2,
              fontWeight: FontWeight.w500,
            ),
          ),
          Container(
            width: 36,
            height: 36,
            decoration: BoxDecoration(
              color: const Color(0xFF1A1A2E),
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: const Color(0xFF2A2A3A)),
            ),
            child: const Icon(Icons.notifications_rounded,
                color: Color(0xFF6C5ECF), size: 18),
          ),
        ],
      ),
    );
  }

  Widget _buildHomeTab() {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const SizedBox(height: 8),
          Padding(
            padding: const EdgeInsets.only(left: 8, bottom: 20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Device ready',
                  style: GoogleFonts.sora(
                    fontSize: 11,
                    color: const Color(0xFF6C5ECF),
                    letterSpacing: 1.5,
                    fontWeight: FontWeight.w500,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  'Push Notifications',
                  style: GoogleFonts.sora(
                    fontSize: 24,
                    fontWeight: FontWeight.w600,
                    color: const Color(0xFFF0EEFF),
                  ),
                ),
                Text(
                  'Firebase Cloud Messaging active',
                  style: GoogleFonts.sora(
                      fontSize: 12, color: const Color(0xFF4A4A6A)),
                ),
              ],
            ),
          ),
          _buildTokenCard(),
          const SizedBox(height: 12),
          _buildLastNotifCard(),
          const SizedBox(height: 20),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'RECENT',
                style: GoogleFonts.sora(
                  fontSize: 10,
                  color: const Color(0xFF444466),
                  letterSpacing: 1.5,
                  fontWeight: FontWeight.w500,
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                decoration: BoxDecoration(
                  color: const Color(0xFF2A2A4A),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Text(
                  '${_notificationLog.length}',
                  style: GoogleFonts.sora(
                      fontSize: 10, color: const Color(0xFF6C5ECF)),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          if (_notificationLog.isEmpty)
            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: const Color(0xFF0F0F1E),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: const Color(0xFF1E1E30)),
              ),
              child: Center(
                child: Text(
                  'No notifications yet',
                  style: GoogleFonts.sora(
                      fontSize: 12, color: const Color(0xFF33334A)),
                ),
              ),
            )
          else
            ..._notificationLog.take(3).map((n) => _buildLogItem(n)),
        ],
      ),
    );
  }

  Widget _buildTokenCard() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: const Color(0xFF12122A),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: const Color(0xFF2A2A4A)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              AnimatedBuilder(
                animation: _pulseController,
                builder: (_, __) => Container(
                  width: 6,
                  height: 6,
                  decoration: BoxDecoration(
                    color: Color.lerp(
                      const Color(0xFF6C5ECF),
                      const Color(0x446C5ECF),
                      _pulseController.value,
                    ),
                    shape: BoxShape.circle,
                  ),
                ),
              ),
              const SizedBox(width: 6),
              Text(
                'FCM REGISTRATION TOKEN',
                style: GoogleFonts.sora(
                  fontSize: 10,
                  color: const Color(0xFF6C5ECF),
                  letterSpacing: 1.5,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            _deviceToken,
            style: const TextStyle(
              fontFamily: 'monospace',
              fontSize: 9.5,
              color: Color(0xFF7A8AAA),
              height: 1.6,
            ),
          ),
          const SizedBox(height: 10),
          Align(
            alignment: Alignment.centerRight,
            child: GestureDetector(
              onTap: () {
                Clipboard.setData(ClipboardData(text: _deviceToken));
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    content: Text('Token copied!'),
                    backgroundColor: Color(0xFF6C5ECF),
                    behavior: SnackBarBehavior.floating,
                    duration: Duration(seconds: 2),
                  ),
                );
              },
              child: Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
                decoration: BoxDecoration(
                  color: const Color(0x186C5ECF),
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: const Color(0x336C5ECF)),
                ),
                child: Text(
                  'Copy token',
                  style: GoogleFonts.sora(
                    fontSize: 10,
                    color: const Color(0xFF6C5ECF),
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildLastNotifCard() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: const Color(0xFF1A2A1A),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: const Color(0xFF2A4A2A)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Row(
                children: [
                  Container(
                    width: 6,
                    height: 6,
                    decoration: const BoxDecoration(
                      color: Color(0xFF4CAF7D),
                      shape: BoxShape.circle,
                    ),
                  ),
                  const SizedBox(width: 6),
                  Text(
                    'LAST RECEIVED',
                    style: GoogleFonts.sora(
                      fontSize: 10,
                      color: const Color(0xFF4CAF7D),
                      letterSpacing: 1.5,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ],
              ),
              if (_lastType != 'none')
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                  decoration: BoxDecoration(
                    color: const Color(0x224CAF7D),
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(color: const Color(0x444CAF7D)),
                  ),
                  child: Text(
                    _lastType,
                    style: GoogleFonts.sora(
                        fontSize: 9, color: const Color(0xFF4CAF7D)),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            _lastMessage,
            style: GoogleFonts.sora(
              fontSize: 13,
              color: const Color(0xFFC8E6C9),
              height: 1.5,
            ),
          ),
          if (_lastTime.isNotEmpty) ...[
            const SizedBox(height: 6),
            Text(
              'Today · $_lastTime',
              style: GoogleFonts.sora(
                  fontSize: 10, color: const Color(0xFF3A5A3A)),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildLogTab() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(24, 20, 24, 12),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'NOTIFICATION LOG',
                style: GoogleFonts.sora(
                  fontSize: 10,
                  color: const Color(0xFF444466),
                  letterSpacing: 1.5,
                  fontWeight: FontWeight.w500,
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                decoration: BoxDecoration(
                  color: const Color(0xFF2A2A4A),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Text(
                  '${_notificationLog.length}',
                  style: GoogleFonts.sora(
                      fontSize: 10, color: const Color(0xFF6C5ECF)),
                ),
              ),
            ],
          ),
        ),
        Expanded(
          child: _notificationLog.isEmpty
              ? Center(
                  child: Text(
                    'No notifications yet',
                    style: GoogleFonts.sora(
                        fontSize: 13, color: const Color(0xFF33334A)),
                  ),
                )
              : ListView.builder(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  itemCount: _notificationLog.length,
                  itemBuilder: (_, i) => _buildLogItem(_notificationLog[i]),
                ),
        ),
      ],
    );
  }

  Widget _buildLogItem(Map<String, String> n) {
    final type = n['type'] ?? 'foreground';
    final colors = {
      'foreground': [const Color(0x226C5ECF), const Color(0xFF6C5ECF)],
      'opened': [const Color(0x224CAF7D), const Color(0xFF4CAF7D)],
      'system': [const Color(0x22F0A822), const Color(0xFFF0A822)],
    };
    final c = colors[type] ?? colors['foreground']!;

    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: const Color(0xFF0F0F1E),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: const Color(0xFF1E1E30)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 32,
            height: 32,
            decoration: BoxDecoration(
              color: c[0],
              borderRadius: BorderRadius.circular(9),
            ),
            child: const Icon(Icons.notifications_rounded,
                size: 16, color: Colors.white54),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  n['msg'] ?? '',
                  style: GoogleFonts.sora(
                    fontSize: 11,
                    color: const Color(0xFFB0B0CC),
                    height: 1.4,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  '${n['time']} · $type',
                  style: const TextStyle(
                    fontSize: 9.5,
                    color: Color(0xFF33334A),
                    fontFamily: 'monospace',
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildNavBar() {
    return Container(
      height: 64,
      decoration: const BoxDecoration(
        color: Color(0xFF0A0A14),
        border: Border(top: BorderSide(color: Color(0xFF1E1E30))),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceAround,
        children: [
          _navItem(0, Icons.home_rounded, 'Home'),
          _navItem(1, Icons.list_rounded, 'Log'),
        ],
      ),
    );
  }

  Widget _navItem(int index, IconData icon, String label) {
    final active = _selectedTab == index;
    return GestureDetector(
      onTap: () => setState(() => _selectedTab = index),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 8),
        decoration: BoxDecoration(
          color: active ? const Color(0x156C5ECF) : Colors.transparent,
          borderRadius: BorderRadius.circular(12),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon,
                color:
                    active ? const Color(0xFF6C5ECF) : const Color(0xFF33334A),
                size: 22),
            const SizedBox(height: 2),
            Text(
              label,
              style: GoogleFonts.sora(
                fontSize: 10,
                color:
                    active ? const Color(0xFF6C5ECF) : const Color(0xFF33334A),
                fontWeight: FontWeight.w500,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
