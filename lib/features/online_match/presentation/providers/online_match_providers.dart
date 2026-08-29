// EN: Riverpod provider for OnlineMatchRepository (Faz 16).
// TR: OnlineMatchRepository için Riverpod provider'ı (Faz 16).
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/online_match_repository.dart';

final onlineMatchRepositoryProvider = Provider<OnlineMatchRepository>((ref) => OnlineMatchRepository());
