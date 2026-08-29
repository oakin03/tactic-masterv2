// EN: Central authentication service. Wraps Firebase Auth + Google Sign-In
//     and owns the users/{uid} profile document lifecycle: creating it on
//     first sign-in (Google or guest/anonymous), and upgrading a guest
//     account by linking it to a Google credential (see project doc section
//     12.4 "Google ile Bağlan").
// TR: Merkezi kimlik doğrulama servisi. Firebase Auth + Google Sign-In'i
//     sarmalar ve users/{uid} profil dokümanının yaşam döngüsünü yönetir:
//     ilk girişte (Google veya misafir/anonim) dokümanı oluşturur, misafir
//     hesabı Google kimlik bilgisiyle birleştirerek yükseltir (bkz. proje
//     dokümanı bölüm 12.4 "Google ile Bağlan").
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:google_sign_in/google_sign_in.dart';

class AuthService {
  AuthService({
    FirebaseAuth? firebaseAuth,
    FirebaseFirestore? firestore,
    GoogleSignIn? googleSignIn,
  })  : _firebaseAuth = firebaseAuth ?? FirebaseAuth.instance,
        _firestore = firestore ?? FirebaseFirestore.instance,
        _googleSignIn = googleSignIn ?? GoogleSignIn();

  final FirebaseAuth _firebaseAuth;
  final FirebaseFirestore _firestore;
  final GoogleSignIn _googleSignIn;

  Stream<User?> authStateChanges() => _firebaseAuth.authStateChanges();

  User? get currentUser => _firebaseAuth.currentUser;

  Future<void> continueAsGuest() async {
    final credential = await _firebaseAuth.signInAnonymously();
    await _ensureUserProfile(credential.user!, isGuest: true);
  }

  Future<void> continueWithGoogle() async {
    final googleUser = await _googleSignIn.signIn();
    if (googleUser == null) {
      // EN: User cancelled the Google account picker.
      // TR: Kullanıcı Google hesap seçim ekranını iptal etti.
      return;
    }

    final googleAuth = await googleUser.authentication;
    final credential = GoogleAuthProvider.credential(
      accessToken: googleAuth.accessToken,
      idToken: googleAuth.idToken,
    );

    final userCredential = await _firebaseAuth.signInWithCredential(credential);
    await _ensureUserProfile(userCredential.user!, isGuest: false);
  }

  /// EN: Links the currently signed-in guest account to a Google account,
  /// so the club/progress survives an app reinstall. Throws if the current
  /// user is not signed in or is not a guest.
  /// TR: Şu an giriş yapmış misafir hesabı bir Google hesabına bağlar, böylece
  /// kulüp/ilerleme uygulama yeniden kurulduğunda kaybolmaz. Mevcut kullanıcı
  /// giriş yapmamışsa veya misafir değilse hata fırlatır.
  Future<void> linkGuestAccountWithGoogle() async {
    final user = _firebaseAuth.currentUser;
    if (user == null || !user.isAnonymous) {
      throw StateError('Only a signed-in guest account can be linked.');
    }

    final googleUser = await _googleSignIn.signIn();
    if (googleUser == null) return;

    final googleAuth = await googleUser.authentication;
    final credential = GoogleAuthProvider.credential(
      accessToken: googleAuth.accessToken,
      idToken: googleAuth.idToken,
    );

    final linkedCredential = await user.linkWithCredential(credential);
    await _firestore.collection('users').doc(linkedCredential.user!.uid).update({
      'isGuest': false,
      'authProviders': FieldValue.arrayUnion(['google']),
    });
  }

  Future<void> signOut() async {
    await _googleSignIn.signOut();
    await _firebaseAuth.signOut();
  }

  Future<void> _ensureUserProfile(User user, {required bool isGuest}) async {
    final docRef = _firestore.collection('users').doc(user.uid);
    final snapshot = await docRef.get();

    if (!snapshot.exists) {
      await docRef.set({
        'authProviders': [isGuest ? 'anonymous' : 'google'],
        'isGuest': isGuest,
        'onboardingCompleted': false,
        'language': 'tr',
        'createdAt': FieldValue.serverTimestamp(),
        'lastLoginAt': FieldValue.serverTimestamp(),
      });
    } else {
      await docRef.update({'lastLoginAt': FieldValue.serverTimestamp()});
    }
  }
}
