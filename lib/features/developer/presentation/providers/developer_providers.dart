// EN: Riverpod provider for DeveloperRepository (Faz 15).
// TR: DeveloperRepository için Riverpod provider'ı (Faz 15).
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/developer_repository.dart';

final developerRepositoryProvider = Provider<DeveloperRepository>((ref) => DeveloperRepository());
