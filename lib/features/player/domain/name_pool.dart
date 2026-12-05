// EN: Shared first/last name pools used everywhere this app generates a
//     player name — the starter squad (SquadRepository) and gacha pack
//     rolls (PackOpeningService) both draw from the same pool so generated
//     players feel consistent regardless of how they were acquired.
// TR: Bu uygulamanın bir oyuncu adı ürettiği her yerde kullanılan
//     paylaşılan ad/soyad havuzları — başlangıç kadrosu (SquadRepository)
//     ve gacha paket zarları (PackOpeningService) aynı havuzdan çeker,
//     böylece üretilen oyuncular nasıl edinildiğinden bağımsız olarak
//     tutarlı hisseder.
import 'dart:math';

// EN: Faz 18 — expanded with foreign first/last names alongside the
//     original Turkish pool (project owner spec: "yabancı isimleri de
//     koyacağız... bu listeyi şimdilik sen oluşturabilirsin ilerde ben
//     değiştiririm" — a placeholder list the developer may draft, the project
//     owner will replace/expand it later).
// TR: Faz 18 — orijinal Türkçe havuzun yanına yabancı ad/soyadlarla
//     genişletildi (proje sahibi talimatı: "yabancı isimleri de
//     koyacağız... bu listeyi şimdilik sen oluşturabilirsin ilerde ben
//     değiştiririm" — geliştiricinin taslak olarak hazırlayabileceği, proje
//     sahibinin ileride değiştireceği/genişleteceği bir yer tutucu liste).
const firstNamePool = [
  // Turkish
  'Emre', 'Kerem', 'Baris', 'Onur', 'Deniz', 'Mert', 'Burak', 'Kaan',
  'Ege', 'Arda', 'Yusuf', 'Berkay', 'Tolga', 'Serkan', 'Ahmet', 'Cem',
  'Ozan', 'Doruk', 'Alp', 'Umut',
  // Foreign
  'Carlos', 'Diego', 'Luca', 'Marco', 'Andre', 'Bruno', 'Kevin', 'Thomas',
  'Lucas', 'Mateo', 'Ivan', 'Marek', 'Erik', 'Lars', 'Pierre', 'Jonas',
  'Nathan', 'Victor', 'Adama', 'Kwame', 'Yusuf', 'Hassan', 'Jamal', 'Malick',
  'Ryo', 'Kenji', 'Wei', 'Jin', 'Igor', 'Dmitri',
];

const lastNamePool = [
  // Turkish
  'Yildiz', 'Kaya', 'Demir', 'Sahin', 'Celik', 'Yildirim', 'Aydin',
  'Ozturk', 'Aslan', 'Dogan', 'Kilic', 'Arslan', 'Polat', 'Korkmaz',
  'Erdogan', 'Guler', 'Tas', 'Ozdemir', 'Ates', 'Bulut',
  // Foreign
  'Silva', 'Santos', 'Ferreira', 'Rossi', 'Bianchi', 'Garcia', 'Fernandez',
  'Muller', 'Schmidt', 'Weber', 'Dubois', 'Lefevre', 'Novak', 'Kowalski',
  'Andersen', 'Karlsson', 'Ndiaye', 'Toure', 'Mensah', 'Okafor', 'Traore',
  'Petrov', 'Ivanov', 'Tanaka', 'Suzuki', 'Wang', 'Chen', 'Kim', 'Park',
  'Costa',
];

String generateRandomName(Random random) {
  final firstName = firstNamePool[random.nextInt(firstNamePool.length)];
  final lastName = lastNamePool[random.nextInt(lastNamePool.length)];
  return '$firstName $lastName';
}
