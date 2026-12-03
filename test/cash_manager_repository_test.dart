import 'package:flutter_test/flutter_test.dart';
import 'package:user_hub/data/cash_manager_repository.dart';

void main() {
  group('Cash Manager money conversion', () {
    test('converts Taka to integer paisa without floating point storage', () {
      expect(CashManagerRepository.parseAmountToPaisa('125.50'), 12550);
      expect(CashManagerRepository.parseAmountToPaisa('1,000'), 100000);
      expect(CashManagerRepository.parseAmountToPaisa('0.01'), 1);
    });

    test('rejects zero, negative, malformed and non-finite values', () {
      for (final value in ['0', '-1', 'abc', 'NaN', 'Infinity', '']) {
        expect(() => CashManagerRepository.parseAmountToPaisa(value), throwsArgumentError);
      }
    });

    test('formats positive and negative paisa accurately', () {
      expect(CashManagerRepository.formatPaisa(12550), '৳125.50');
      expect(CashManagerRepository.formatPaisa(5), '৳0.05');
      expect(CashManagerRepository.formatPaisa(-500), '-৳5.00');
    });
  });
}
