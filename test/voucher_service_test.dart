import 'package:bible_study_app/services/voucher_service.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('VoucherService', () {
    test('validates generated CYB codes and accepts hyphens/spaces/lowercase',
        () {
      for (var seed = 10000; seed < 10025; seed++) {
        final code = VoucherService.generateCode(seed);
        expect(code.startsWith('CYB'), isTrue);
        expect(code.length, 9);
        expect(VoucherService.isValid(code), isTrue);
        expect(
          VoucherService.isValid('cyb-${code.substring(3)}'),
          isTrue,
        );
        expect(
          VoucherService.isValid('  CYB ${code.substring(3)}  '),
          isTrue,
        );
      }
    });

    test('rejects invalid check digit, wrong prefix, or wrong length', () {
      final valid = VoucherService.generateCode(48291);
      final wrongCheck = (int.parse(valid[8]) + 1) % 10;
      final tampered = '${valid.substring(0, 8)}$wrongCheck';

      expect(VoucherService.isValid(tampered), isFalse);
      expect(VoucherService.isValid('ABC482913'), isFalse);
      expect(VoucherService.isValid('CYB12345'), isFalse);
      expect(VoucherService.isValid('CYB1234567'), isFalse);
      expect(VoucherService.isValid(''), isFalse);
    });
  });
}
