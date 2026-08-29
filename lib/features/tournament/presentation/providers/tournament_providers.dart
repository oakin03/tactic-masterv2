// EN: Riverpod provider for TournamentRepository (Faz 19).
// TR: TournamentRepository için Riverpod provider'ı (Faz 19).
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/tournament_repository.dart';

final tournamentRepositoryProvider = Provider<TournamentRepository>((ref) => TournamentRepository());
