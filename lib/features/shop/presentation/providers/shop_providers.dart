// EN: Riverpod providers exposing ShopRepository/PackOpeningService and the
//     current user's live wallet stream (project doc sections 9/10/12).
// TR: ShopRepository/PackOpeningService'i ve mevcut kullanıcının canlı
//     cüzdan stream'ini sunan Riverpod provider'ları.
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/pack_opening_service.dart';
import '../../data/shop_repository.dart';
import '../../domain/models/wallet.dart';

final shopRepositoryProvider = Provider<ShopRepository>((ref) => ShopRepository());

final packOpeningServiceProvider = Provider<PackOpeningService>((ref) => PackOpeningService());

final currentWalletProvider = StreamProvider<Wallet>((ref) {
  final uid = FirebaseAuth.instance.currentUser?.uid;
  if (uid == null) return Stream.value(const Wallet.zero());
  return ref.watch(shopRepositoryProvider).watchWallet(uid);
});
