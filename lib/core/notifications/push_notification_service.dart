import 'dart:async';

import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart'
    show TargetPlatform, defaultTargetPlatform, kIsWeb;
import 'package:flutter_local_notifications/flutter_local_notifications.dart';

import '../../models/models.dart';
import '../services/app_logger.dart';

/// Android sistem bildirim kanalları (FCM HTTP v1 `channel_id` ve topic adlarıyla birebir).
class PushChannelIds {
  PushChannelIds._();

  static const group = 'betakilit_group';
  static const update = 'betakilit_update';
  static const campaign = 'betakilit_campaign';

  static String forChannel(NotificationChannel channel) => switch (channel) {
        NotificationChannel.group => group,
        NotificationChannel.update => update,
        NotificationChannel.campaign => campaign,
      };
}

/// Ön plan / arka plan bildirim etkileşimlerini temsil eden hafif olay.
class PushMessageEvent {
  const PushMessageEvent({
    required this.title,
    required this.body,
    required this.channel,
    required this.route,
    this.data = const {},
  });

  final String title;
  final String body;
  final NotificationChannel channel;
  final String route;
  final Map<String, String> data;
}

/// Arka plan / kapalı durumda gelen FCM mesajları için top-level işleyici.
@pragma('vm:entry-point')
Future<void> firebaseMessagingBackgroundHandler(RemoteMessage message) async {
  try {
    if (Firebase.apps.isEmpty) {
      await Firebase.initializeApp();
    }
  } catch (_) {
    // google-services.json yoksa veya test ortamındaysa sessizce geç.
  }
}

/// Sistem bildirimi (FCM) soyutlaması.
/// `google-services.json` veya Supabase olmadan da sıfır çökme ile çalışır.
abstract class PushNotificationService {
  bool get isAvailable;

  Future<void> init({
    required void Function(String route) onRouteRequested,
    required void Function(String token) onTokenChanged,
    void Function(PushMessageEvent event)? onForegroundMessage,
  });

  Future<bool> requestPermission();
  Future<String?> getToken();
  Future<void> syncTopicPreferences(NotificationPreferences prefs);
  void dispose();
}

/// Testler ve masaüstü/demo ortamı için ağ/Firebase çağrısı yapmayan adaptör.
class MockPushNotificationService implements PushNotificationService {
  MockPushNotificationService({this.permissionResult = true, this.mockToken});

  final bool permissionResult;
  final String? mockToken;

  final Set<String> subscribedTopics = {};
  bool initialized = false;
  bool permissionRequested = false;

  @override
  bool get isAvailable => false;

  @override
  Future<void> init({
    required void Function(String route) onRouteRequested,
    required void Function(String token) onTokenChanged,
    void Function(PushMessageEvent event)? onForegroundMessage,
  }) async {
    initialized = true;
  }

  @override
  Future<bool> requestPermission() async {
    permissionRequested = true;
    return permissionResult;
  }

  @override
  Future<String?> getToken() async => mockToken;

  @override
  Future<void> syncTopicPreferences(NotificationPreferences prefs) async {
    if (prefs.groupReminders) {
      subscribedTopics.add(PushChannelIds.group);
    } else {
      subscribedTopics.remove(PushChannelIds.group);
    }
    if (prefs.appUpdates) {
      subscribedTopics.add(PushChannelIds.update);
    } else {
      subscribedTopics.remove(PushChannelIds.update);
    }
    if (prefs.campaigns) {
      subscribedTopics.add(PushChannelIds.campaign);
    } else {
      subscribedTopics.remove(PushChannelIds.campaign);
    }
  }

  @override
  void dispose() {}
}

/// Gerçek Android/iOS Firebase Cloud Messaging + ön plan banner adaptörü.
/// `google-services.json` eksikse veya Firebase başlatılamazsa güvenli şekilde
/// pasif kalır ve uygulamayı asla çökertmez.
class FirebasePushNotificationService implements PushNotificationService {
  FirebasePushNotificationService({FlutterLocalNotificationsPlugin? localPlugin})
      : _local = localPlugin ?? FlutterLocalNotificationsPlugin();

  final FlutterLocalNotificationsPlugin _local;
  bool _available = false;
  bool _channelsReady = false;
  StreamSubscription<RemoteMessage>? _onMessageSub;
  StreamSubscription<RemoteMessage>? _onOpenedSub;
  StreamSubscription<String>? _onTokenSub;

  @override
  bool get isAvailable => _available;

  bool get _isAndroid =>
      !kIsWeb && defaultTargetPlatform == TargetPlatform.android;

  @override
  Future<void> init({
    required void Function(String route) onRouteRequested,
    required void Function(String token) onTokenChanged,
    void Function(PushMessageEvent event)? onForegroundMessage,
  }) async {
    await _ensureLocalChannels(onRouteRequested);

    try {
      if (Firebase.apps.isEmpty) {
        await Firebase.initializeApp();
      }
      _available = true;
    } catch (e) {
      // google-services.json henüz eklenmemişse beklenen durum; sessizce pasif kal.
      AppLogger.info('Firebase unavailable (local/demo mode): $e');
      _available = false;
      return;
    }

    try {
      FirebaseMessaging.onBackgroundMessage(firebaseMessagingBackgroundHandler);
      final messaging = FirebaseMessaging.instance;

      _onMessageSub = FirebaseMessaging.onMessage.listen((message) {
        final event = _toEvent(message);
        if (event == null) return;
        onForegroundMessage?.call(event);
        _showForegroundBanner(event);
      });

      _onOpenedSub = FirebaseMessaging.onMessageOpenedApp.listen((message) {
        final route = (message.data['route'] ?? 'discover').toString();
        onRouteRequested(route);
      });

      final initial = await messaging.getInitialMessage();
      if (initial != null) {
        final route = (initial.data['route'] ?? 'discover').toString();
        onRouteRequested(route);
      }

      // ignore: deprecated_member_use
      _onTokenSub = messaging.onTokenRefresh.listen(onTokenChanged);
    } catch (e, st) {
      AppLogger.error('FirebaseMessaging listeners failed', error: e, stackTrace: st);
    }
  }

  Future<void> _ensureLocalChannels(
    void Function(String route) onRouteRequested,
  ) async {
    if (_channelsReady) return;
    try {
      const settings = InitializationSettings(
        android: AndroidInitializationSettings('@mipmap/ic_launcher'),
      );
      await _local.initialize(
        settings: settings,
        onDidReceiveNotificationResponse: (resp) {
          final payload = resp.payload;
          if (payload != null && payload.isNotEmpty) {
            onRouteRequested(payload);
          }
        },
      );
      if (_isAndroid) {
        final android = _local.resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin>();
        if (android != null) {
          await android.createNotificationChannel(
            const AndroidNotificationChannel(
              PushChannelIds.group,
              'Grup Hatırlatmaları',
              description: '14 günlük kapalı beta günlük kontrol ve grup duyuruları.',
              importance: Importance.high,
            ),
          );
          await android.createNotificationChannel(
            const AndroidNotificationChannel(
              PushChannelIds.update,
              'Sürüm Güncellemeleri',
              description: 'Yeni BetaKilit sürümleri ve önemli düzeltmeler.',
              importance: Importance.defaultImportance,
            ),
          );
          await android.createNotificationChannel(
            const AndroidNotificationChannel(
              PushChannelIds.campaign,
              'Kampanya ve Bonuslar',
              description: 'Kişiye özel Keşfet puan çarpanları ve duyurular.',
              importance: Importance.defaultImportance,
            ),
          );
        }
      }
      _channelsReady = true;
    } catch (e) {
      AppLogger.info('Local notification channel setup skipped: $e');
    }
  }

  PushMessageEvent? _toEvent(RemoteMessage msg) {
    final title =
        msg.notification?.title ?? msg.data['title']?.toString() ?? '';
    final body = msg.notification?.body ?? msg.data['body']?.toString() ?? '';
    if (title.isEmpty && body.isEmpty) return null;
    final rawChannel = msg.data['channel']?.toString() ?? 'group';
    final channel = NotificationChannel.fromWire(rawChannel);
    final route = (msg.data['route'] ?? 'discover').toString();
    final data = msg.data.map((k, v) => MapEntry(k, v.toString()));
    return PushMessageEvent(
      title: title,
      body: body,
      channel: channel,
      route: route,
      data: data,
    );
  }

  Future<void> _showForegroundBanner(PushMessageEvent event) async {
    if (!_channelsReady) return;
    try {
      final channelId = PushChannelIds.forChannel(event.channel);
      final isHigh = event.channel == NotificationChannel.group;
      await _local.show(
        id: DateTime.now().millisecondsSinceEpoch % 100000,
        title: event.title,
        body: event.body,
        notificationDetails: NotificationDetails(
          android: AndroidNotificationDetails(
            channelId,
            switch (event.channel) {
              NotificationChannel.group => 'Grup Hatırlatmaları',
              NotificationChannel.update => 'Sürüm Güncellemeleri',
              NotificationChannel.campaign => 'Kampanya ve Bonuslar',
            },
            importance: isHigh ? Importance.high : Importance.defaultImportance,
            priority: isHigh ? Priority.high : Priority.defaultPriority,
          ),
        ),
        payload: event.route,
      );
    } catch (e) {
      AppLogger.info('Foreground banner display skipped: $e');
    }
  }

  @override
  Future<bool> requestPermission() async {
    var granted = false;
    if (_isAndroid) {
      try {
        final android = _local.resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin>();
        granted = (await android?.requestNotificationsPermission()) ?? false;
      } catch (_) {}
    }
    if (!_available) return granted;
    try {
      final settings = await FirebaseMessaging.instance.requestPermission(
        alert: true,
        badge: true,
        sound: true,
      );
      return settings.authorizationStatus == AuthorizationStatus.authorized ||
          settings.authorizationStatus == AuthorizationStatus.provisional ||
          granted;
    } catch (_) {
      return granted;
    }
  }

  @override
  Future<String?> getToken() async {
    if (!_available) return null;
    try {
      // ignore: deprecated_member_use
      return await FirebaseMessaging.instance.getToken();
    } catch (e) {
      AppLogger.info('FCM getToken skipped: $e');
      return null;
    }
  }

  @override
  Future<void> syncTopicPreferences(NotificationPreferences prefs) async {
    if (!_available) return;
    final messaging = FirebaseMessaging.instance;
    try {
      if (prefs.groupReminders) {
        await messaging.subscribeToTopic(PushChannelIds.group);
      } else {
        await messaging.unsubscribeFromTopic(PushChannelIds.group);
      }
      if (prefs.appUpdates) {
        await messaging.subscribeToTopic(PushChannelIds.update);
      } else {
        await messaging.unsubscribeFromTopic(PushChannelIds.update);
      }
      if (prefs.campaigns) {
        await messaging.subscribeToTopic(PushChannelIds.campaign);
      } else {
        await messaging.unsubscribeFromTopic(PushChannelIds.campaign);
      }
    } catch (e) {
      AppLogger.info('FCM topic sync skipped: $e');
    }
  }

  @override
  void dispose() {
    _onMessageSub?.cancel();
    _onOpenedSub?.cancel();
    _onTokenSub?.cancel();
  }
}
