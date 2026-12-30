import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';

import '../firebase_options.dart';
import 'round_record.dart';

/// How saving a round's score is going, for the results screen.
enum SaveState { saving, saved, waiting, failed }

/// Signs the player in as a guest and saves their rounds in Firestore.
///
/// The game never waits for this: with no connection, rounds play as before.
class ScoreService {
  ScoreService._();

  static final ScoreService instance = ScoreService._();

  /// Firebase for Windows is only meant for development, so the Windows
  /// version stays offline.
  static bool get supported =>
      kIsWeb ||
      defaultTargetPlatform == TargetPlatform.android ||
      defaultTargetPlatform == TargetPlatform.iOS;

  Future<User>? _guest;

  /// Signs in ahead of the first save. Safe to call without a connection.
  void start() {
    if (!supported) return;
    unawaited(_signIn().then<void>((_) {}, onError: (Object e) {
      debugPrint('Guest sign-in failed, will try again after a round: $e');
    }));
  }

  /// The guest signed in on this device, or a new one the first time. A
  /// failed try is forgotten, so the next call starts again.
  Future<User> _signIn() => _guest ??= _connect().onError<Object>((e, stack) {
        _guest = null;
        Error.throwWithStackTrace(e, stack);
      });

  Future<User> _connect() async {
    if (Firebase.apps.isEmpty) {
      await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);
    }
    final auth = FirebaseAuth.instance;
    // The first event comes once any earlier sign-in has been restored.
    final returning = await auth.authStateChanges().first;
    if (returning != null) return returning;
    return (await auth.signInAnonymously()).user!;
  }

  /// Saves one finished round under the player's own ID.
  Future<SaveState> save(RoundRecord round) async {
    try {
      final guest = await _signIn().timeout(const Duration(seconds: 15));
      await FirebaseFirestore.instance
          .collection('players')
          .doc(guest.uid)
          .collection('rounds')
          .doc()
          .set({...round.toMap(), 'playedAt': FieldValue.serverTimestamp()})
          // Without a connection Firestore holds the write and sends it later.
          .timeout(const Duration(seconds: 10), onTimeout: () => throw const _StillSending());
      return SaveState.saved;
    } on _StillSending {
      return SaveState.waiting;
    } catch (e) {
      debugPrint('Could not save the round: $e');
      return SaveState.failed;
    }
  }
}

class _StillSending implements Exception {
  const _StillSending();
}
