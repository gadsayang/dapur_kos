import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';

import '../models/recipe_model.dart';
import '../storage/local_storage_service.dart';

@pragma('vm:entry-point')
Future<void> firebaseMessagingBackgroundHandler(RemoteMessage message) async {
  try {
    if (Firebase.apps.isEmpty) {
      await Firebase.initializeApp();
    }
  } catch (_) {}
  debugPrint('FCM Background message: ${message.messageId}');
}

class FirebaseService {
  static const String _channelId = 'dapur_kos_channel';
  static const String _channelName = 'Notifikasi DapurKos';
  static const String _channelDesc =
      'Notifikasi resep harian dan pengingat memasak DapurKos';

  final FirebaseAuth _auth;
  final FirebaseFirestore _firestore;
  final FirebaseMessaging _messaging;
  final FlutterLocalNotificationsPlugin _localNotifications;

  bool _fcmInitialized = false;

  FirebaseService({
    FirebaseAuth? auth,
    FirebaseFirestore? firestore,
    FirebaseMessaging? messaging,
    FlutterLocalNotificationsPlugin? localNotifications,
  }) : _auth = auth ?? FirebaseAuth.instance,
       _firestore = firestore ?? FirebaseFirestore.instance,
       _messaging = messaging ?? FirebaseMessaging.instance,
       _localNotifications =
           localNotifications ?? FlutterLocalNotificationsPlugin();

  Stream<User?> get authStateChanges => _auth.authStateChanges();
  User? get currentUser => _auth.currentUser;

  Future<UserCredential> signInWithEmail({
    required String email,
    required String password,
  }) {
    return _auth.signInWithEmailAndPassword(
      email: email.trim(),
      password: password,
    );
  }

  Future<UserCredential> registerWithEmail({
    required String name,
    required String email,
    required String password,
  }) async {
    final credential = await _auth.createUserWithEmailAndPassword(
      email: email.trim(),
      password: password,
    );
    final trimmedName = name.trim();
    if (trimmedName.isNotEmpty && credential.user != null) {
      await credential.user!.updateDisplayName(trimmedName);
      await credential.user!.reload();
    }
    if (credential.user != null) {
      await _firestore.collection('users').doc(credential.user!.uid).set({
        'displayName': trimmedName.isEmpty ? 'Anak Kos' : trimmedName,
        'email': email.trim(),
        'updatedAt': FieldValue.serverTimestamp(),
      }, SetOptions(merge: true));
    }
    return credential;
  }

  Future<void> signOut() => _auth.signOut();

  // ---------------- Firestore: Favorites ----------------

  CollectionReference<Map<String, dynamic>> _favoritesCol(String uid) =>
      _firestore.collection('users').doc(uid).collection('favorites');

  CollectionReference<Map<String, dynamic>> _notesCol(String uid) =>
      _firestore.collection('users').doc(uid).collection('notes');

  Stream<List<Recipe>> favoritesStream(String uid) {
    return _favoritesCol(uid)
        .orderBy('updatedAt', descending: true)
        .snapshots()
        .map(
          (snap) => snap.docs
              .map((doc) => Recipe.fromJson(doc.data()))
              .where((r) => r.id.isNotEmpty)
              .toList(),
        );
  }

  Future<void> upsertFavorite(String uid, Recipe recipe) {
    return _favoritesCol(uid).doc(recipe.id).set(recipe.toJson());
  }

  Future<void> deleteFavorite(String uid, String recipeId) {
    return _favoritesCol(uid).doc(recipeId).delete();
  }

  // ---------------- Firestore: Notes ----------------

  Stream<List<RecipeNote>> notesStream(String uid) {
    return _notesCol(uid)
        .orderBy('updatedAt', descending: true)
        .snapshots()
        .map(
          (snap) => snap.docs
              .map((doc) => RecipeNote.fromFirestore(doc.data(), doc.id))
              .toList(),
        );
  }

  Future<void> upsertNote(String uid, RecipeNote note) {
    return _notesCol(uid).doc(note.id).set(note.toFirestore());
  }

  Future<void> deleteNote(String uid, String noteId) {
    return _notesCol(uid).doc(noteId).delete();
  }

  // ---------------- FCM ----------------

  Future<void> initNotifications({
    String? uid,
    void Function(RemoteMessage message)? onMessageOpened,
  }) async {
    if (_fcmInitialized) {
      if (uid != null) {
        await saveFcmToken(uid);
      }
      return;
    }

    try {
      await _messaging.requestPermission(
        alert: true,
        badge: true,
        sound: true,
        provisional: false,
      );

      if (!kIsWeb) {
        const androidInit = AndroidInitializationSettings(
          '@mipmap/ic_launcher',
        );
        const initSettings = InitializationSettings(android: androidInit);
        await _localNotifications.initialize(initSettings);

        const androidChannel = AndroidNotificationChannel(
          _channelId,
          _channelName,
          description: _channelDesc,
          importance: Importance.high,
        );
        await _localNotifications
            .resolvePlatformSpecificImplementation<
                AndroidFlutterLocalNotificationsPlugin>()
            ?.createNotificationChannel(androidChannel);
      }

      // Foreground message handler
      FirebaseMessaging.onMessage.listen((RemoteMessage message) async {
        final notification = message.notification;
        if (notification != null && !kIsWeb) {
          await _localNotifications.show(
            notification.hashCode,
            notification.title ?? 'DapurKos',
            notification.body ?? 'Ada update resep hemat untukmu!',
            const NotificationDetails(
              android: AndroidNotificationDetails(
                _channelId,
                _channelName,
                channelDescription: _channelDesc,
                importance: Importance.high,
                priority: Priority.high,
              ),
            ),
          );
        }
      });

      // Background tap handler
      FirebaseMessaging.onMessageOpenedApp.listen((RemoteMessage message) {
        onMessageOpened?.call(message);
      });

      // Terminated state handler
      final initialMessage = await _messaging.getInitialMessage();
      if (initialMessage != null) {
        onMessageOpened?.call(initialMessage);
      }

      // Token refresh
      // ignore: deprecated_member_use
      _messaging.onTokenRefresh.listen((token) {
        debugPrint('FCM Token refreshed: $token');
        final activeUid = uid ?? _auth.currentUser?.uid;
        if (activeUid != null) {
          _saveTokenToFirestore(activeUid, token);
        }
      });

      _fcmInitialized = true;
      if (uid != null) {
        await saveFcmToken(uid);
      }
    } catch (e) {
      debugPrint('FCM init skipped/error: $e');
    }
  }

  Future<void> saveFcmToken(String uid) async {
    try {
      // ignore: deprecated_member_use
      final token = await _messaging.getToken();
      if (token != null && token.isNotEmpty) {
        debugPrint('FCM Token: $token');
        await _saveTokenToFirestore(uid, token);
      }
    } catch (e) {
      debugPrint('Save FCM token error: $e');
    }
  }

  Future<void> _saveTokenToFirestore(String uid, String token) {
    return _firestore.collection('users').doc(uid).set({
      'fcmToken': token,
      'updatedAt': FieldValue.serverTimestamp(),
    }, SetOptions(merge: true));
  }
}
