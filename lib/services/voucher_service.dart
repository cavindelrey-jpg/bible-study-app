class VoucherService {
  static final RegExp _pattern = RegExp(r'^CYB(\d{5})(\d)$');

  const VoucherService();

  /// Normalizes a raw voucher input by uppercasing and removing spaces/hyphens.
  static String normalize(String raw) {
    return raw.toUpperCase().replaceAll(RegExp(r'[\s\-]+'), '').trim();
  }

  /// Computes the deterministic check digit for a 5-digit payload string.
  static int computeCheckDigit(String fiveDigits) {
    var sum = 0;
    for (var i = 0; i < fiveDigits.length; i++) {
      sum += int.parse(fiveDigits[i]);
    }
    return (sum * 7 + 3) % 10;
  }

  /// Validates a `CYB` voucher code completely offline.
  /// Format: `CYB` + 5 digits + 1 check digit, where
  /// `(sum(first 5 digits) * 7 + 3) % 10 == 6th digit`.
  static bool isValid(String raw) {
    final normalized = normalize(raw);
    final match = _pattern.firstMatch(normalized);
    if (match == null) return false;
    final payload = match.group(1)!;
    final checkDigit = int.parse(match.group(2)!);
    return computeCheckDigit(payload) == checkDigit;
  }

  /// Generates a valid `CYB` voucher code from a 5-digit numeric seed (0..99999).
  static String generateCode(int seed) {
    final safeSeed = seed.abs() % 100000;
    final payload = safeSeed.toString().padLeft(5, '0');
    final check = computeCheckDigit(payload);
    return 'CYB$payload$check';
  }
}
