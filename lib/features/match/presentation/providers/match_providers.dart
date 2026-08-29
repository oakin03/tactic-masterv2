// EN: Riverpod providers exposing MatchHistoryRepository and
//     LeagueSeasonService (Faz 11 — replaced LeaguePromotionService).
// TR: MatchHistoryRepository'i ve LeagueSeasonService'i sunan Riverpod
//     provider'ları (Faz 11 — LeaguePromotionService'in yerini aldı).
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/league_season_service.dart';
import '../../data/match_history_repository.dart';

final matchHistoryRepositoryProvider =
    Provider<MatchHistoryRepository>((ref) => MatchHistoryRepository());

final leagueSeasonServiceProvider =
    Provider<LeagueSeasonService>((ref) => LeagueSeasonService());
