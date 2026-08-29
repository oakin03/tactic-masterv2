// EN: Faz 19 — the online tournament's eligibility gate. Project owner
//     spec (verbatim, Turkish): "Bu turnuvaya platin ligine gelmiş(veya
//     daha yukarı liglerde olan) kullanıcılar katılabilecek sadece" — only
//     clubs that reached the Platinum league (or, in the future, a league
//     above it) may enter. Kept as this one isolated, obviously-named
//     function rather than inlined at every call site so raising the bar
//     later — if a 5th LeagueType above Platinum is ever added — is a
//     one-line change here instead of a hunt across the codebase. Mirrors
//     workers/src/tournament.ts's identically-scoped
//     isEligibleLeagueTypeCode (the Worker re-checks this itself against
//     the club's own Firestore document rather than trusting the client —
//     see that function's header — this Dart version exists purely so the
//     CLIENT can show/hide the registration UI without waiting on a
//     network round trip).
// TR: Faz 19 — online turnuvanın uygunluk kapısı. Proje sahibi talimatı
//     (birebir, Türkçe): "Bu turnuvaya platin ligine gelmiş(veya daha
//     yukarı liglerde olan) kullanıcılar katılabilecek sadece" — sadece
//     Platin ligine ulaşmış (ya da ileride, onun üzerindeki bir lige)
//     kulüpler katılabilir. Her çağrı noktasına gömülmek yerine bu tek
//     izole, açıkça adlandırılmış fonksiyon olarak tutulur, böylece ileride
//     çıtayı yükseltmek — Platin'in üzerinde bir 5. LeagueType eklenirse —
//     kod tabanında bir avlanma yerine burada tek satırlık bir değişiklik
//     olur. workers/src/tournament.ts'in aynı kapsamlı
//     isEligibleLeagueTypeCode'unu yansıtır (Worker bunu client'a
//     güvenmek yerine kulübün kendi Firestore dokümanına karşı kendisi
//     yeniden kontrol eder — bkz. o fonksiyonun başlığı — bu Dart sürümü
//     sadece CLIENT'ın bir ağ gidiş-dönüşünü beklemeden kayıt UI'ını
//     gösterip/gizleyebilmesi için var).
import '../../club/domain/models/league_type.dart';

bool isEligibleForTournament(LeagueType leagueType) => leagueType == LeagueType.platinum;
