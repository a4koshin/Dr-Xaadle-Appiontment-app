import 'package:dr_xaadle/app/widgets/app_user_error.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('resolveAppUserError', () {
    test('maps empty input to a generic fallback', () {
      final error = resolveAppUserError(null);
      expect(error.title, 'Something went wrong');
      expect(error.message, contains('try again'));
      expect(error.icon, AppUserErrorIcon.generic);
    });

    test('maps connection failures', () {
      final error = resolveAppUserError(
        'Unable to reach the server. Check your connection.',
      );
      expect(error.title, 'Connection issue');
      expect(error.icon, AppUserErrorIcon.connection);
      expect(error.message.toLowerCase(), contains('internet'));
    });

    test('maps timeouts', () {
      final error = resolveAppUserError('Connection timed out. Please try again.');
      expect(error.title, 'Request timed out');
      expect(error.icon, AppUserErrorIcon.connection);
    });

    test('maps auth / session errors', () {
      final error = resolveAppUserError('Unauthorized: jwt expired');
      expect(error.title, 'Session expired');
      expect(error.icon, AppUserErrorIcon.session);
    });

    test('never surfaces raw Prisma text', () {
      const raw =
          "Invalid `prisma.appointment.findMany()` invocation: "
          "The column `appointments.completedAt` does not exist in the "
          'current database.';
      final error = resolveAppUserError(raw);
      expect(error.title, 'Couldn’t load your data');
      expect(error.icon, AppUserErrorIcon.server);
      expect(error.message.toLowerCase(), isNot(contains('prisma')));
      expect(error.message.toLowerCase(), isNot(contains('completedat')));
      expect(error.message.toLowerCase(), isNot(contains('invocation')));
    });

    test('keeps short human-readable API messages', () {
      final error = resolveAppUserError('Diagnosis is required.');
      expect(error.title, 'Something went wrong');
      expect(error.message, 'Diagnosis is required.');
    });

    test('maps raw Zod length errors to booking-friendly copy', () {
      final error = resolveAppUserError(
        'Too small: expected string to have >=5 characters',
      );
      expect(error.title, 'Check your details');
      expect(error.message.toLowerCase(), contains('5 characters'));
      expect(error.message.toLowerCase(), isNot(contains('too small')));
    });
  });

  group('friendlyErrorMessage', () {
    test('returns only the user-facing body', () {
      expect(
        friendlyErrorMessage('SocketException: Failed host lookup'),
        contains('internet'),
      );
    });
  });
}
