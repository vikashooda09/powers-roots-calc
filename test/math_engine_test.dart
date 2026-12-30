import 'package:flutter_test/flutter_test.dart';
import 'package:powers_roots_calc/math_engine.dart';

void main() {
  group('MathEngine powers', () {
    test('handles zero and negative zero', () {
      for (final input in ['0', '-0', '0.00']) {
        final p = MathEngine.parseDecimal(input);
        expect(p.isValid, isTrue);
        expect(p.isZero, isTrue);
        expect(MathEngine.computePower(p, 2).raw, '0');
        expect(MathEngine.computePower(p, 3).raw, '0');
      }
    });

    test('computes exact integer and negative powers', () {
      final p = MathEngine.parseDecimal('-3');
      expect(MathEngine.computePower(p, 2).formatted, '9');
      expect(MathEngine.computePower(p, 3).formatted, '−27');
      expect(MathEngine.computePower(p, 3).raw, '-27');
    });

    test('avoids floating-point drift on decimals', () {
      final p = MathEngine.parseDecimal('0.1');
      expect(MathEngine.computePower(p, 2).raw, '0.01');
      expect(MathEngine.computePower(p, 3).raw, '0.001');

      final p2 = MathEngine.parseDecimal('2.5');
      expect(MathEngine.computePower(p2, 2).raw, '6.25');
      expect(MathEngine.computePower(p2, 3).raw, '15.625');
    });

    test('handles large exact integers via BigInt', () {
      final p = MathEngine.parseDecimal('123456789');
      expect(MathEngine.computePower(p, 2).raw, '15241578750190521');
      expect(MathEngine.computePower(p, 3).raw, '1881676371789154860897069');
    });
  });

  group('MathEngine roots (underroot & undercube)', () {
    test('detects exact perfect squares and cubes', () {
      final p64 = MathEngine.parseDecimal('64');
      final sr = MathEngine.computeRoot(p64, 2);
      final cr = MathEngine.computeRoot(p64, 3);
      expect(sr.exact, isTrue);
      expect(sr.raw, '8');
      expect(cr.exact, isTrue);
      expect(cr.raw, '4');

      final p1000 = MathEngine.parseDecimal('1000');
      final cr1000 = MathEngine.computeRoot(p1000, 3);
      expect(cr1000.exact, isTrue);
      expect(cr1000.raw, '10');
    });

    test('detects exact decimal roots', () {
      expect(MathEngine.computeRoot(MathEngine.parseDecimal('2.25'), 2).raw, '1.5');
      expect(MathEngine.computeRoot(MathEngine.parseDecimal('0.25'), 2).raw, '0.5');
      expect(MathEngine.computeRoot(MathEngine.parseDecimal('0.125'), 3).raw, '0.5');
      expect(MathEngine.computeRoot(MathEngine.parseDecimal('-0.008'), 3).raw, '-0.2');
    });

    test('handles negative roots properly (imaginary sqrt, real cbrt)', () {
      final pNeg9 = MathEngine.parseDecimal('-9');
      final sr = MathEngine.computeRoot(pNeg9, 2);
      expect(sr.imaginary, isTrue);
      expect(sr.exact, isTrue);
      expect(sr.raw, '3i');
      expect(sr.formatted, '3i');

      final pNeg27 = MathEngine.parseDecimal('-27');
      final cr = MathEngine.computeRoot(pNeg27, 3);
      expect(cr.imaginary, isFalse);
      expect(cr.exact, isTrue);
      expect(cr.raw, '-3');
      expect(cr.formatted, '−3');
    });

    test('rounds non-perfect roots cleanly', () {
      final p2 = MathEngine.parseDecimal('2');
      expect(MathEngine.computeRoot(p2, 2).raw, '1.4142135624');
      expect(MathEngine.computeRoot(p2, 3).raw, '1.2599210499');
    });

    test('supports huge exact scientific values and rejects invalid text', () {
      final pHuge = MathEngine.parseDecimal('1e200');
      expect(MathEngine.computeRoot(pHuge, 2).exact, isTrue);
      expect(MathEngine.computeRoot(pHuge, 2).raw, '1e+100');

      final bad = MathEngine.parseDecimal('abc');
      expect(bad.isValid, isFalse);
      expect(bad.error, isNotNull);
    });

    test('steps decimals cleanly without floating-point drift', () {
      expect(MathEngine.stepDecimal('0.1', 1), '1.1');
      expect(MathEngine.stepDecimal('1.5', -1), '0.5');
      expect(MathEngine.stepDecimal('0.5', -1), '-0.5');
    });
  });
}
