// EN: Placeholder wallet-related constants (project doc sections 10/12).
//     Match rewards are the developer's placeholder per the project plan — tune
//     after playtesting. [iapWorkerBaseUrl] is the deployed Cloudflare
//     Worker's URL (see workers/README.md for how to deploy it and get
//     this value) — until it's filled in, real-money purchases will fail
//     to validate, which is expected: the Worker needs its own one-time
//     Cloudflare account setup that only the project owner can do (see
//     workers/README.md).
// TR: Cüzdanla ilgili yer tutucu sabitler (proje dokümanı bölüm 10/12).
//     Maç ödülleri proje planına göre geliştiricinin yer tutucusudur — playtest
//     sonrası ince ayar yapılacak. [iapWorkerBaseUrl], dağıtılmış
//     Cloudflare Worker'ın URL'sidir (nasıl dağıtılacağı ve bu değerin
//     nasıl alınacağı için bkz. workers/README.md) — doldurulana kadar
//     gerçek parayla satın almalar doğrulanamayacak, bu beklenen bir
//     durumdur: Worker'ın sadece proje sahibinin yapabileceği bir kerelik
//     Cloudflare hesap kurulumuna ihtiyacı var (bkz. workers/README.md).
const matchRewardWin = 20;
const matchRewardDraw = 10;
const matchRewardLoss = 5;

const iapWorkerBaseUrl = String.fromEnvironment(
  'IAP_WORKER_BASE_URL',
  defaultValue: 'https://tactic-master-iap.oakin03.workers.dev',
);
