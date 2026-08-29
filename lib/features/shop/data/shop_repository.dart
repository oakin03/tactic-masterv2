// EN: Reads/writes the club's economy wallet (project doc section 10) and
//     calls the Cloudflare Worker that verifies real-money Google Play
//     purchases (section 12). Pack opening isn't here — see
//     PackOpeningService — since it needs the club's current league type
//     and a transaction shared with the wallet deduction. softCurrency is
//     owner-writable directly (see firestore.rules — same low-stakes trust
//     model as tactics/statsOffline: no online opponent to be unfair to);
//     diamonds is not — firestore.rules rejects any client write that
//     changes it, so [claimIapPurchase] is the only path a diamond balance
//     can ever change, and even that only after the Worker independently
//     verifies the purchase with Google and writes the increment itself
//     using its own service-account credentials (which bypass these rules
//     the way the Admin SDK would — see workers/src/index.ts).
// TR: Kulübün ekonomi cüzdanını okur/yazar (proje dokümanı bölüm 10) ve
//     gerçek parayla Google Play satın almalarını doğrulayan Cloudflare
//     Worker'ı çağırır (bölüm 12). Paket açma burada değil — bkz.
//     PackOpeningService — çünkü kulübün mevcut lig türüne ve cüzdan
//     düşümüyle paylaşılan bir transaction'a ihtiyacı var. softCurrency
//     doğrudan sahip tarafından yazılabilir (bkz. firestore.rules — aynı
//     tactics/statsOffline düşük-riskli güven modeli: haksızlık edilecek
//     bir online rakip yok); diamonds değil — firestore.rules onu
//     değiştiren her client yazmasını reddeder, bu yüzden
//     [claimIapPurchase] bir elmas bakiyesinin değişebileceği tek yoldur,
//     o da sadece Worker satın almayı Google ile bağımsız olarak
//     doğruladıktan ve artışı kendi servis hesabı kimlik bilgileriyle
//     (bu kuralları Admin SDK'nın yapacağı gibi atlayan — bkz.
//     workers/src/index.ts) yazdıktan sonra.
import 'dart:convert';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:http/http.dart' as http;

import 'wallet_reward_config.dart';
import '../domain/models/wallet.dart';

class IapValidationException implements Exception {
  IapValidationException(this.message);
  final String message;
}

class ShopRepository {
  ShopRepository({FirebaseFirestore? firestore, http.Client? httpClient})
      : _firestore = firestore ?? FirebaseFirestore.instance,
        _httpClient = httpClient ?? http.Client();

  final FirebaseFirestore _firestore;
  final http.Client _httpClient;

  Stream<Wallet> watchWallet(String clubId) {
    return _firestore
        .collection('clubs')
        .doc(clubId)
        .collection('wallet')
        .doc('current')
        .snapshots()
        .map((doc) => Wallet.fromFirestore(doc.data()));
  }

  Future<void> earnSoftCurrencyForMatch(
    String clubId, {
    required bool won,
    required bool drew,
    // EN: Faz 18 — the Stadium facility's wired effect: +10% matchday
    //     revenue per level above 1.
    // TR: Faz 18 — Stadyum tesisinin bağlanmış etkisi: 1'in üzerindeki her
    //     seviye için +%10 maçday geliri.
    int stadiumLevel = 1,
  }) {
    final baseReward = won ? matchRewardWin : (drew ? matchRewardDraw : matchRewardLoss);
    final reward = (baseReward * (1 + (stadiumLevel - 1) * 0.1)).round();
    return _firestore
        .collection('clubs')
        .doc(clubId)
        .collection('wallet')
        .doc('current')
        .set({'softCurrency': FieldValue.increment(reward)}, SetOptions(merge: true));
  }

  /// EN: Sends a completed Google Play purchase to the verification Worker
  /// (see workers/src/index.ts). [idToken] proves which club is claiming
  /// the purchase; the Worker independently re-verifies with Google before
  /// granting anything, so this call is safe to retry.
  /// TR: Tamamlanmış bir Google Play satın almasını doğrulama Worker'ına
  /// gönderir (bkz. workers/src/index.ts). [idToken] hangi kulübün satın
  /// almayı talep ettiğini kanıtlar; Worker herhangi bir şey vermeden önce
  /// Google ile bağımsız olarak yeniden doğrular, bu yüzden bu çağrı
  /// tekrar denenebilir.
  Future<void> claimIapPurchase({
    required String idToken,
    required String productId,
    required String purchaseToken,
  }) async {
    final response = await _httpClient.post(
      Uri.parse('$iapWorkerBaseUrl/validateIapReceipt'),
      headers: {
        'Authorization': 'Bearer $idToken',
        'Content-Type': 'application/json',
      },
      body: jsonEncode({'productId': productId, 'purchaseToken': purchaseToken}),
    );

    if (response.statusCode != 200) {
      throw IapValidationException('Worker returned ${response.statusCode}: ${response.body}');
    }
  }
}
