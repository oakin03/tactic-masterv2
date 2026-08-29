// EN: Firestore security rules unit tests (project doc section 15/Phase 9
//     — "güvenlik sürekli ele alınmalı, sona bırakılmamalı"). Runs against
//     the local Firestore emulator (via `firebase emulators:exec`) — this
//     needs no Blaze billing account, the emulator is a pure local dev
//     tool. Covers every collection in firestore.rules, with special
//     attention to the one field-level security boundary in this project:
//     clubs/{clubId}/wallet/current.diamonds must never be INCREASED by any
//     client write, though the client may legitimately DECREASE it when
//     spending (see firestore.rules' header comment for why — only the
//     Cloudflare Worker, authenticating as a privileged GCP service account
//     that bypasses these rules, may ever grant more).
// TR: Firestore güvenlik kuralları birim testleri (proje dokümanı bölüm
//     15/Faz 9 — "güvenlik sürekli ele alınmalı, sona bırakılmamalı").
//     Yerel Firestore emülatörüne karşı çalışır (`firebase
//     emulators:exec` ile) — bir Blaze faturalandırma hesabı gerekmez,
//     emülatör tamamen yerel bir geliştirme aracıdır. firestore.rules'daki
//     her koleksiyonu kapsar, bu projedeki tek alan-seviyesi güvenlik
//     sınırına özel dikkatle: clubs/{clubId}/wallet/current.diamonds
//     hiçbir client yazmasıyla ARTIRILAMAZ olmalı, ama client harcama
//     yaparken onu meşru şekilde AZALTABİLİR (nedeni için
//     firestore.rules'ın başlık yorumuna bakın — sadece bu kuralları
//     atlayan ayrıcalıklı bir GCP servis hesabı olarak kimlik doğrulayan
//     Cloudflare Worker daha fazlasını verebilir).
import { test, before, after } from 'node:test';
import assert from 'node:assert/strict';
import fs from 'node:fs';
import {
  initializeTestEnvironment,
  assertSucceeds,
  assertFails,
} from '@firebase/rules-unit-testing';
import {
  doc,
  setDoc,
  getDoc,
  updateDoc,
  deleteDoc,
  collection,
  addDoc,
} from 'firebase/firestore';

let testEnv;

before(async () => {
  testEnv = await initializeTestEnvironment({
    projectId: 'tactic-master-4492b',
    firestore: {
      rules: fs.readFileSync('../firestore.rules', 'utf8'),
      host: '127.0.0.1',
      port: 8080,
    },
  });
});

after(async () => {
  await testEnv.cleanup();
});

const OWNER_UID = 'owner-uid';
const OTHER_UID = 'other-uid';

function ownerDb() {
  return testEnv.authenticatedContext(OWNER_UID).firestore();
}
function otherDb() {
  return testEnv.authenticatedContext(OTHER_UID).firestore();
}
function anonDb() {
  return testEnv.unauthenticatedContext().firestore();
}

async function seedClub(clubId = OWNER_UID) {
  await testEnv.withSecurityRulesDisabled(async (context) => {
    const db = context.firestore();
    await setDoc(doc(db, 'clubs', clubId), {
      name: 'Test Club',
      currentLeague: { type: 'bronze', level: 5 },
    });
  });
}

test.beforeEach(async () => {
  await testEnv.clearFirestore();
  await seedClub();
});

test('users: owner can create/read/update own profile, not delete', async () => {
  const db = ownerDb();
  await assertSucceeds(setDoc(doc(db, 'users', OWNER_UID), { isGuest: true }));
  await assertSucceeds(getDoc(doc(db, 'users', OWNER_UID)));
  await assertSucceeds(updateDoc(doc(db, 'users', OWNER_UID), { onboardingCompleted: true }));
  await assertFails(deleteDoc(doc(db, 'users', OWNER_UID)));
});

test('users: another user cannot read/write someone else\'s profile', async () => {
  const db = otherDb();
  await assertFails(getDoc(doc(db, 'users', OWNER_UID)));
  await assertFails(setDoc(doc(db, 'users', OWNER_UID), { isGuest: true }));
});

test('users: unauthenticated cannot read/write', async () => {
  const db = anonDb();
  await assertFails(getDoc(doc(db, 'users', OWNER_UID)));
});

test('clubs: owner can read/create/update, not delete; others denied', async () => {
  const owner = ownerDb();
  await assertSucceeds(getDoc(doc(owner, 'clubs', OWNER_UID)));
  await assertSucceeds(updateDoc(doc(owner, 'clubs', OWNER_UID), { name: 'Renamed' }));
  await assertFails(deleteDoc(doc(owner, 'clubs', OWNER_UID)));

  const other = otherDb();
  await assertFails(getDoc(doc(other, 'clubs', OWNER_UID)));
});

test('players: owner can create/update/read, not delete; others denied', async () => {
  const owner = ownerDb();
  const playerRef = doc(collection(owner, 'clubs', OWNER_UID, 'players'));
  await assertSucceeds(setDoc(playerRef, { name: 'Emre Yildiz', overallRating: 60 }));
  await assertSucceeds(updateDoc(playerRef, { overallRating: 65 }));
  await assertFails(deleteDoc(playerRef));

  const other = otherDb();
  await assertFails(getDoc(doc(other, 'clubs', OWNER_UID, 'players', playerRef.id)));
});

test('tactics: owner full read/create/update, no delete', async () => {
  const owner = ownerDb();
  const ref = doc(owner, 'clubs', OWNER_UID, 'tactics', 'current');
  await assertSucceeds(setDoc(ref, { formation: '4-4-2' }));
  await assertSucceeds(updateDoc(ref, { formation: '4-3-3' }));
  await assertFails(deleteDoc(ref));
});

test('offlineLeagueHistory matches: owner create/read/delete, no update', async () => {
  const owner = ownerDb();
  const matchRef = doc(collection(owner, 'clubs', OWNER_UID, 'offlineLeagueHistory', 'bronze_5', 'matches'));
  await assertSucceeds(setDoc(matchRef, { homeScore: 2, awayScore: 0 }));
  await assertFails(updateDoc(matchRef, { homeScore: 3 }));
  await assertSucceeds(deleteDoc(matchRef));
});

test('statsOffline: owner create/update, no delete', async () => {
  const owner = ownerDb();
  const ref = doc(owner, 'clubs', OWNER_UID, 'statsOffline', 'current');
  await assertSucceeds(setDoc(ref, { totalMatches: 1 }));
  await assertSucceeds(updateDoc(ref, { totalMatches: 2 }));
  await assertFails(deleteDoc(ref));
});

test('statsOnline: owner can read, never write', async () => {
  const owner = ownerDb();
  const ref = doc(owner, 'clubs', OWNER_UID, 'statsOnline', 'current');
  await assertSucceeds(getDoc(ref));
  await assertFails(setDoc(ref, { totalMatches: 1 }));
});

test('trophies: owner create/update, no delete', async () => {
  const owner = ownerDb();
  const ref = doc(owner, 'clubs', OWNER_UID, 'trophies', 'bronze');
  await assertSucceeds(setDoc(ref, { offlineCount: 0, onlineCount: 0 }));
  await assertSucceeds(updateDoc(ref, { offlineCount: 1 }));
  await assertFails(deleteDoc(ref));
});

test('wallet: owner can create with diamonds = 0', async () => {
  const owner = ownerDb();
  const ref = doc(owner, 'clubs', OWNER_UID, 'wallet', 'current');
  await assertSucceeds(setDoc(ref, { diamonds: 0, softCurrency: 0 }));
});

test('wallet: owner CANNOT create with a non-zero diamonds value', async () => {
  const owner = ownerDb();
  const ref = doc(owner, 'clubs', OWNER_UID, 'wallet', 'current');
  await assertFails(setDoc(ref, { diamonds: 500, softCurrency: 0 }));
});

test('wallet: owner can freely update softCurrency as long as diamonds is unchanged', async () => {
  const owner = ownerDb();
  const ref = doc(owner, 'clubs', OWNER_UID, 'wallet', 'current');
  await testEnv.withSecurityRulesDisabled(async (context) => {
    await setDoc(doc(context.firestore(), 'clubs', OWNER_UID, 'wallet', 'current'), {
      diamonds: 50,
      softCurrency: 100,
    });
  });

  await assertSucceeds(setDoc(ref, { diamonds: 50, softCurrency: 250 }, { merge: true }));
});

test('wallet: owner CANNOT increase diamonds via a client write — the core security boundary', async () => {
  const owner = ownerDb();
  const ref = doc(owner, 'clubs', OWNER_UID, 'wallet', 'current');
  await testEnv.withSecurityRulesDisabled(async (context) => {
    await setDoc(doc(context.firestore(), 'clubs', OWNER_UID, 'wallet', 'current'), {
      diamonds: 50,
      softCurrency: 100,
    });
  });

  await assertFails(setDoc(ref, { diamonds: 999, softCurrency: 100 }, { merge: true }));
  await assertFails(updateDoc(ref, { diamonds: 51 }));
});

test('wallet: owner CAN decrease diamonds via a client write — spending on a diamond-cost pack or facility upgrade', async () => {
  const owner = ownerDb();
  const ref = doc(owner, 'clubs', OWNER_UID, 'wallet', 'current');
  await testEnv.withSecurityRulesDisabled(async (context) => {
    await setDoc(doc(context.firestore(), 'clubs', OWNER_UID, 'wallet', 'current'), {
      diamonds: 50,
      softCurrency: 100,
    });
  });

  // EN/TR: This is exactly PackOpeningService's write shape when spending
  // diamonds on pack_2/pack_3 — computed new balance, same transaction
  // pattern facility upgrades reuse (Faz 13).
  await assertSucceeds(updateDoc(ref, { diamonds: 0 }));
});

test('wallet: no one can delete a wallet document', async () => {
  const owner = ownerDb();
  await testEnv.withSecurityRulesDisabled(async (context) => {
    await setDoc(doc(context.firestore(), 'clubs', OWNER_UID, 'wallet', 'current'), {
      diamonds: 0,
      softCurrency: 0,
    });
  });
  await assertFails(deleteDoc(doc(owner, 'clubs', OWNER_UID, 'wallet', 'current')));
});

test('wallet: another user cannot read or write someone else\'s wallet', async () => {
  const other = otherDb();
  const ref = doc(other, 'clubs', OWNER_UID, 'wallet', 'current');
  await assertFails(getDoc(ref));
  await assertFails(setDoc(ref, { diamonds: 0, softCurrency: 0 }));
});

test('purchases: owner can create and read, never update or delete', async () => {
  const owner = ownerDb();
  const purchasesRef = collection(owner, 'clubs', OWNER_UID, 'purchases');
  await assertSucceeds(addDoc(purchasesRef, { type: 'pack', packId: 'pack_1' }));

  const docRef = doc(owner, 'clubs', OWNER_UID, 'purchases', 'fixed-id');
  await assertSucceeds(setDoc(docRef, { type: 'iap_diamonds' }));
  await assertFails(updateDoc(docRef, { type: 'pack' }));
  await assertFails(deleteDoc(docRef));
});

test('purchases: another user cannot read or write', async () => {
  const other = otherDb();
  await assertFails(getDoc(doc(other, 'clubs', OWNER_UID, 'purchases', 'x')));
  await assertFails(setDoc(doc(other, 'clubs', OWNER_UID, 'purchases', 'x'), { type: 'pack' }));
});

test('facilities: owner can create/read/update, not delete (Faz 13)', async () => {
  const owner = ownerDb();
  const ref = doc(owner, 'clubs', OWNER_UID, 'facilities', 'current');
  await assertSucceeds(setDoc(ref, { training_ground: 1 }));
  await assertSucceeds(getDoc(ref));
  await assertSucceeds(updateDoc(ref, { training_ground: 2 }));
  await assertFails(deleteDoc(ref));
});

test('facilities: another user cannot read or write', async () => {
  const other = otherDb();
  const ref = doc(other, 'clubs', OWNER_UID, 'facilities', 'current');
  await assertFails(getDoc(ref));
  await assertFails(setDoc(ref, { training_ground: 1 }));
});

test('seasonPass: owner can create with premiumUnlocked = false (Faz 14)', async () => {
  const owner = ownerDb();
  const ref = doc(owner, 'clubs', OWNER_UID, 'seasonPass', 'current');
  await assertSucceeds(setDoc(ref, { seasonId: 'season_1', xp: 0, premiumUnlocked: false }));
});

test('seasonPass: owner CANNOT create with premiumUnlocked = true', async () => {
  const owner = ownerDb();
  const ref = doc(owner, 'clubs', OWNER_UID, 'seasonPass', 'current');
  await assertFails(setDoc(ref, { seasonId: 'season_1', xp: 0, premiumUnlocked: true }));
});

test('seasonPass: owner can freely update xp/claimedTiers as long as premiumUnlocked stays false', async () => {
  const owner = ownerDb();
  const ref = doc(owner, 'clubs', OWNER_UID, 'seasonPass', 'current');
  await testEnv.withSecurityRulesDisabled(async (context) => {
    await setDoc(doc(context.firestore(), 'clubs', OWNER_UID, 'seasonPass', 'current'), {
      seasonId: 'season_1',
      xp: 0,
      premiumUnlocked: false,
    });
  });

  await assertSucceeds(updateDoc(ref, { xp: 300 }));
  await assertSucceeds(updateDoc(ref, { claimedFreeTiers: [1, 2] }));
});

test('seasonPass: owner CANNOT flip premiumUnlocked from false to true — the core security boundary (Faz 14)', async () => {
  const owner = ownerDb();
  const ref = doc(owner, 'clubs', OWNER_UID, 'seasonPass', 'current');
  await testEnv.withSecurityRulesDisabled(async (context) => {
    await setDoc(doc(context.firestore(), 'clubs', OWNER_UID, 'seasonPass', 'current'), {
      seasonId: 'season_1',
      xp: 500,
      premiumUnlocked: false,
    });
  });

  await assertFails(updateDoc(ref, { premiumUnlocked: true }));
  await assertFails(setDoc(ref, { premiumUnlocked: true, xp: 500 }, { merge: true }));
});

test('seasonPass: a write that resubmits premiumUnlocked = true once already true is allowed', async () => {
  const owner = ownerDb();
  const ref = doc(owner, 'clubs', OWNER_UID, 'seasonPass', 'current');
  await testEnv.withSecurityRulesDisabled(async (context) => {
    await setDoc(doc(context.firestore(), 'clubs', OWNER_UID, 'seasonPass', 'current'), {
      seasonId: 'season_1',
      xp: 500,
      premiumUnlocked: true,
    });
  });

  // EN/TR: This is the write shape SeasonPassRepository's tier-claim
  // transaction makes — it re-writes the whole document, including
  // whatever premiumUnlocked already was.
  await assertSucceeds(setDoc(ref, { seasonId: 'season_1', xp: 500, premiumUnlocked: true, claimedFreeTiers: [1] }));
});

test('seasonPass: another user cannot read or write', async () => {
  const other = otherDb();
  const ref = doc(other, 'clubs', OWNER_UID, 'seasonPass', 'current');
  await assertFails(getDoc(ref));
  await assertFails(setDoc(ref, { premiumUnlocked: false }));
});

test('trophies: owner CANNOT create with a non-zero onlineCount (Faz 16)', async () => {
  const owner = ownerDb();
  const ref = doc(owner, 'clubs', OWNER_UID, 'trophies', 'bronze');
  await assertFails(setDoc(ref, { offlineCount: 0, onlineCount: 3 }));
});

test('trophies: owner can freely rewrite offlineCount as long as onlineCount does not increase', async () => {
  const owner = ownerDb();
  const ref = doc(owner, 'clubs', OWNER_UID, 'trophies', 'bronze');
  await testEnv.withSecurityRulesDisabled(async (context) => {
    await setDoc(doc(context.firestore(), 'clubs', OWNER_UID, 'trophies', 'bronze'), {
      offlineCount: 2,
      onlineCount: 5,
    });
  });

  await assertSucceeds(setDoc(ref, { offlineCount: 3, onlineCount: 5 }));
});

test('trophies: owner CANNOT increase onlineCount via a client write — only the online matchmaking Worker may (Faz 16)', async () => {
  const owner = ownerDb();
  const ref = doc(owner, 'clubs', OWNER_UID, 'trophies', 'online_tournament');
  await testEnv.withSecurityRulesDisabled(async (context) => {
    await setDoc(doc(context.firestore(), 'clubs', OWNER_UID, 'trophies', 'online_tournament'), {
      offlineCount: 0,
      onlineCount: 1,
    });
  });

  await assertFails(updateDoc(ref, { onlineCount: 2 }));
});

test('onlineMatchHistory: owner read-only, no client write (Faz 16)', async () => {
  const owner = ownerDb();
  const ref = doc(owner, 'clubs', OWNER_UID, 'onlineMatchHistory', 'match1');
  await assertFails(setDoc(ref, { opponentName: 'Rakip', homeScore: 1, awayScore: 0 }));
  await testEnv.withSecurityRulesDisabled(async (context) => {
    await setDoc(doc(context.firestore(), 'clubs', OWNER_UID, 'onlineMatchHistory', 'match1'), {
      opponentName: 'Rakip',
    });
  });
  await assertSucceeds(getDoc(ref));
});

test('onlineMatchHistory: another user cannot read', async () => {
  await testEnv.withSecurityRulesDisabled(async (context) => {
    await setDoc(doc(context.firestore(), 'clubs', OWNER_UID, 'onlineMatchHistory', 'match1'), {
      opponentName: 'Rakip',
    });
  });
  const other = otherDb();
  await assertFails(getDoc(doc(other, 'clubs', OWNER_UID, 'onlineMatchHistory', 'match1')));
});

test('onlineMatchmakingQueue: owner can read and delete their own entry, cannot create/update it directly (Faz 16)', async () => {
  const owner = ownerDb();
  const ref = doc(owner, 'onlineMatchmakingQueue', OWNER_UID);
  await assertFails(setDoc(ref, { clubName: 'Test FC', squadAverageRating: 60, leagueTypeCode: 'bronze' }));

  await testEnv.withSecurityRulesDisabled(async (context) => {
    await setDoc(doc(context.firestore(), 'onlineMatchmakingQueue', OWNER_UID), {
      clubName: 'Test FC',
      squadAverageRating: 60,
      leagueTypeCode: 'bronze',
    });
  });
  await assertSucceeds(getDoc(ref));
  await assertSucceeds(deleteDoc(ref));
});

test('onlineMatchmakingQueue: another user cannot read or delete someone else\'s entry', async () => {
  await testEnv.withSecurityRulesDisabled(async (context) => {
    await setDoc(doc(context.firestore(), 'onlineMatchmakingQueue', OWNER_UID), {
      clubName: 'Test FC',
      squadAverageRating: 60,
      leagueTypeCode: 'bronze',
    });
  });
  const other = otherDb();
  await assertFails(getDoc(doc(other, 'onlineMatchmakingQueue', OWNER_UID)));
  await assertFails(deleteDoc(doc(other, 'onlineMatchmakingQueue', OWNER_UID)));
});

test('onlineMatches: a participant can read, write is always denied (Faz 16)', async () => {
  await testEnv.withSecurityRulesDisabled(async (context) => {
    await setDoc(doc(context.firestore(), 'onlineMatches', 'match1'), {
      clubAId: OWNER_UID,
      clubBId: OTHER_UID,
      scoreA: 2,
      scoreB: 1,
    });
  });

  const owner = ownerDb();
  const other = otherDb();
  await assertSucceeds(getDoc(doc(owner, 'onlineMatches', 'match1')));
  await assertSucceeds(getDoc(doc(other, 'onlineMatches', 'match1')));
  await assertFails(setDoc(doc(owner, 'onlineMatches', 'match1'), { scoreA: 5 }, { merge: true }));
});

test('onlineMatches: a non-participant cannot read the match', async () => {
  await testEnv.withSecurityRulesDisabled(async (context) => {
    await setDoc(doc(context.firestore(), 'onlineMatches', 'match1'), {
      clubAId: OWNER_UID,
      clubBId: OWNER_UID,
      scoreA: 2,
      scoreB: 1,
    });
  });
  const other = otherDb();
  await assertFails(getDoc(doc(other, 'onlineMatches', 'match1')));
});

test('identity: owner full read/create/update, no delete (club identity: crest + kits)', async () => {
  const owner = ownerDb();
  const ref = doc(owner, 'clubs', OWNER_UID, 'identity', 'current');
  await assertSucceeds(setDoc(ref, { crest: { shapeId: 'circle' } }));
  await assertSucceeds(getDoc(ref));
  await assertSucceeds(updateDoc(ref, { crest: { shapeId: 'star' } }));
  // EN/TR: Overwriting again (not a create-once guard) must still succeed
  // — see club_identity_repository.dart's header for why.
  await assertSucceeds(setDoc(ref, { crest: { shapeId: 'hexagon' } }));
  await assertFails(deleteDoc(ref));
});

test('identity: another user cannot read or write', async () => {
  const other = otherDb();
  const ref = doc(other, 'clubs', OWNER_UID, 'identity', 'current');
  await assertFails(getDoc(ref));
  await assertFails(setDoc(ref, { crest: { shapeId: 'circle' } }));
});

test('default deny: an undeclared top-level collection is denied for everyone', async () => {
  const owner = ownerDb();
  await assertFails(getDoc(doc(owner, 'someRandomCollection', 'doc1')));
  await assertFails(setDoc(doc(owner, 'someRandomCollection', 'doc1'), { x: 1 }));
});

test('wallet: creating with ONLY softCurrency (no diamonds field at all) — as earnSoftCurrencyForMatch does on a brand-new wallet', async () => {
  const owner = ownerDb();
  const ref = doc(owner, 'clubs', OWNER_UID, 'wallet', 'current');
  await assertSucceeds(setDoc(ref, { softCurrency: 20 }, { merge: true }));
});

test('wallet: updating with a merge write that OMITS diamonds entirely (as earnSoftCurrencyForMatch does) preserves the existing diamonds value for the rule', async () => {
  const owner = ownerDb();
  const ref = doc(owner, 'clubs', OWNER_UID, 'wallet', 'current');
  await testEnv.withSecurityRulesDisabled(async (context) => {
    await setDoc(doc(context.firestore(), 'clubs', OWNER_UID, 'wallet', 'current'), {
      diamonds: 50,
      softCurrency: 100,
    });
  });

  // EN/TR: This is exactly the write shape ShopRepository.earnSoftCurrencyForMatch
  // makes — merge:true, diamonds field omitted entirely.
  await assertSucceeds(setDoc(ref, { softCurrency: 120 }, { merge: true }));
});
