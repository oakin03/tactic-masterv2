// EN: Unit tests for computeAuthGateRedirect, the pure decision function
//     behind the router's auth/onboarding guard (project doc section 13).
// TR: Router'ın auth/onboarding korumasının arkasındaki saf karar
//     fonksiyonu computeAuthGateRedirect için birim testleri (proje dokümanı
//     bölüm 13).
import 'package:flutter_test/flutter_test.dart';
import 'package:tactic_master/app/router.dart';

void main() {
  group('computeAuthGateRedirect', () {
    test('never redirects away from the intro screen', () {
      expect(
        computeAuthGateRedirect(
          currentLocation: '/',
          isSignedIn: false,
          clubExists: false,
          onboardingCompleted: false,
        ),
        isNull,
      );
    });

    test('signed-out user is sent to /auth', () {
      expect(
        computeAuthGateRedirect(
          currentLocation: '/home',
          isSignedIn: false,
          clubExists: false,
          onboardingCompleted: false,
        ),
        '/auth',
      );
    });

    test('signed-out user already on /auth is not redirected', () {
      expect(
        computeAuthGateRedirect(
          currentLocation: '/auth',
          isSignedIn: false,
          clubExists: false,
          onboardingCompleted: false,
        ),
        isNull,
      );
    });

    test('signed-in user without a club is sent to /club-setup', () {
      expect(
        computeAuthGateRedirect(
          currentLocation: '/home',
          isSignedIn: true,
          clubExists: false,
          onboardingCompleted: false,
        ),
        '/club-setup',
      );
    });

    test('signed-in user with a club but no onboarding is sent to /tutorial',
        () {
      expect(
        computeAuthGateRedirect(
          currentLocation: '/home',
          isSignedIn: true,
          clubExists: true,
          onboardingCompleted: false,
        ),
        '/tutorial',
      );
    });

    test('signed-in user with a club but no onboarding is NOT redirected away from the identity wizard',
        () {
      expect(
        computeAuthGateRedirect(
          currentLocation: '/club-setup/identity',
          isSignedIn: true,
          clubExists: true,
          onboardingCompleted: false,
        ),
        isNull,
      );
    });

    test('fully onboarded user sitting on a gated screen is sent to /home',
        () {
      for (final gated in ['/auth', '/club-setup', '/club-setup/identity', '/tutorial']) {
        expect(
          computeAuthGateRedirect(
            currentLocation: gated,
            isSignedIn: true,
            clubExists: true,
            onboardingCompleted: true,
          ),
          '/home',
        );
      }
    });

    test('fully onboarded user browsing elsewhere is not redirected', () {
      expect(
        computeAuthGateRedirect(
          currentLocation: '/settings',
          isSignedIn: true,
          clubExists: true,
          onboardingCompleted: true,
        ),
        isNull,
      );
    });
  });
}
