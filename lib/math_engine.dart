import 'dart:math' as math;

enum CalcMode { powers, roots }

class ParsedDecimal {
  const ParsedDecimal({
    required this.isEmpty,
    required this.isZero,
    this.error,
    this.sign = 1,
    this.coeff,
    this.coeffDigits = 0,
    this.coeffStr = '0',
    this.exp10 = 0,
    this.isExactBig = false,
    this.absNumeric = 0,
    this.displayNum = '0',
    this.rawClean = '0',
  });

  const ParsedDecimal.empty()
    : isEmpty = true,
      isZero = false,
      error = null,
      sign = 1,
      coeff = null,
      coeffDigits = 0,
      coeffStr = '0',
      exp10 = 0,
      isExactBig = false,
      absNumeric = 0,
      displayNum = '',
      rawClean = '';

  const ParsedDecimal.invalid(String message)
    : isEmpty = false,
      isZero = false,
      error = message,
      sign = 1,
      coeff = null,
      coeffDigits = 0,
      coeffStr = '0',
      exp10 = 0,
      isExactBig = false,
      absNumeric = 0,
      displayNum = '',
      rawClean = '';

  final bool isEmpty;
  final bool isZero;
  final String? error;
  final int sign;
  final BigInt? coeff;
  final int coeffDigits;
  final String coeffStr;
  final int exp10;
  final bool isExactBig;
  final double absNumeric;
  final String displayNum;
  final String rawClean;

  bool get isValid => !isEmpty && error == null;
}

class CalcValue {
  const CalcValue({
    required this.raw,
    required this.formatted,
    this.note,
    this.sign = 1,
    this.exact = true,
    this.imaginary = false,
    this.absNumeric = 0,
  });

  final String raw;
  final String formatted;
  final String? note;
  final int sign;
  final bool exact;
  final bool imaginary;
  final double absNumeric;

  String get compact {
    final clean = formatted.replaceFirst(RegExp(r'^≈\s*'), '');
    if (clean.length <= 10) return clean;
    if (raw.contains('e')) return clean;
    final hasI = raw.endsWith('i');
    final suffix = hasI ? 'i' : '';
    final n = double.tryParse(hasI ? raw.substring(0, raw.length - 1) : raw);
    if (n != null && n.isFinite && n.abs() >= 1000 && n.abs() < 1e15) {
      final abs = n.abs();
      final prefix = n < 0 ? '−' : '';
      String trim(double v) {
        final s = v.toStringAsFixed(1);
        return s.endsWith('.0') ? s.substring(0, s.length - 2) : s;
      }

      if (abs >= 1e12) return '$prefix${trim(abs / 1e12)}T$suffix';
      if (abs >= 1e9) return '$prefix${trim(abs / 1e9)}B$suffix';
      if (abs >= 1e6) return '$prefix${trim(abs / 1e6)}M$suffix';
      return '$prefix${trim(abs / 1e3)}K$suffix';
    }
    return '${clean.substring(0, 8)}…$suffix';
  }
}

class MathEngine {
  MathEngine._();

  static const int maxExactCoeffDigits = 250;
  static const int maxFormattedIntDigits = 100;
  static const int maxFormattedDecDigits = 48;
  static const int rootDecimalPrecision = 10;

  static final RegExp _numPattern = RegExp(
    r'^([+-]?)(\d+(?:\.\d*)?|\.\d+)(?:[eE]([+-]?\d+))?$',
  );

  static const Map<String, String> _superscripts = {
    '0': '⁰',
    '1': '¹',
    '2': '²',
    '3': '³',
    '4': '⁴',
    '5': '⁵',
    '6': '⁶',
    '7': '⁷',
    '8': '⁸',
    '9': '⁹',
    '-': '⁻',
    '+': '⁺',
  };

  static String toSuperscript(int exponent) {
    final s = exponent.toString();
    final buf = StringBuffer();
    for (final ch in s.split('')) {
      buf.write(_superscripts[ch] ?? ch);
    }
    return buf.toString();
  }

  static String addCommas(String intStr) {
    if (intStr.length <= 3) return intStr;
    final buf = StringBuffer();
    final len = intStr.length;
    for (var i = 0; i < len; i++) {
      if (i > 0 && (len - i) % 3 == 0) {
        buf.write(',');
      }
      buf.write(intStr[i]);
    }
    return buf.toString();
  }

  static String formatInputDisplay(String raw) {
    if (raw.isEmpty) return '0';
    final cleaned = raw.replaceAll('−', '-');
    final isNeg = cleaned.startsWith('-');
    final body = isNeg ? cleaned.substring(1) : cleaned;
    final dotIdx = body.indexOf('.');
    String formattedBody;
    if (body.contains('e') || body.contains('E')) {
      formattedBody = body;
    } else if (dotIdx >= 0) {
      final intPart = body.substring(0, dotIdx);
      final fracPart = body.substring(dotIdx + 1);
      formattedBody = '${addCommas(intPart.isEmpty ? '0' : intPart)}.$fracPart';
    } else {
      formattedBody = addCommas(body);
    }
    return isNeg ? '−$formattedBody' : formattedBody;
  }

  static ParsedDecimal parseDecimal(String raw) {
    final cleaned = raw
        .trim()
        .replaceAll(RegExp(r'[,\s_]'), '')
        .replaceAll(RegExp(r'[−–—]'), '-');
    if (cleaned.isEmpty) return const ParsedDecimal.empty();

    final match = _numPattern.firstMatch(cleaned);
    if (match == null) {
      return const ParsedDecimal.invalid(
        'Enter a valid number (integers, decimals, or e-notation).',
      );
    }

    final sign = match.group(1) == '-' ? -1 : 1;
    var mantissa = match.group(2)!;
    final expGroup = match.group(3);
    final expPart = expGroup == null ? 0 : int.tryParse(expGroup);
    if (expPart == null || expPart.abs() > 100000) {
      return const ParsedDecimal.invalid(
        'Exponent is outside the supported range (±100,000).',
      );
    }

    var fracDigits = 0;
    final dotIdx = mantissa.indexOf('.');
    if (dotIdx >= 0) {
      fracDigits = mantissa.length - dotIdx - 1;
      mantissa = mantissa.substring(0, dotIdx) + mantissa.substring(dotIdx + 1);
    }

    mantissa = mantissa.replaceFirst(RegExp(r'^0+'), '');
    if (mantissa.isEmpty) {
      return ParsedDecimal(
        isEmpty: false,
        isZero: true,
        sign: 1,
        coeff: BigInt.zero,
        coeffDigits: 1,
        coeffStr: '0',
        exp10: 0,
        isExactBig: true,
        absNumeric: 0,
        displayNum: '0',
        rawClean: '0',
      );
    }

    var exp10 = expPart - fracDigits;
    while (mantissa.endsWith('0')) {
      mantissa = mantissa.substring(0, mantissa.length - 1);
      exp10 += 1;
    }

    final coeff = BigInt.parse(mantissa);
    final formatted = _formatDecimalValue(sign, coeff, exp10, allowHint: false);
    final absNum = _computeAbsNumeric(mantissa, exp10);

    return ParsedDecimal(
      isEmpty: false,
      isZero: false,
      sign: sign,
      coeff: coeff,
      coeffDigits: mantissa.length,
      coeffStr: mantissa,
      exp10: exp10,
      isExactBig: mantissa.length <= maxExactCoeffDigits,
      absNumeric: absNum,
      displayNum: formatted.formatted,
      rawClean: formatted.raw,
    );
  }

  static double _log10(double x) => math.log(x) / math.ln10;

  static double _computeAbsNumeric(String mantissa, int exp10) {
    final headLen = math.min(15, mantissa.length);
    final head = double.parse(mantissa.substring(0, headLen));
    final log10Val = _log10(head) + (mantissa.length - headLen) + exp10;
    if (log10Val > 308) return double.infinity;
    if (log10Val < -308) return 0;
    return math.pow(10, log10Val).toDouble();
  }

  static ({String text, String raw}) _scientific(
    String digits,
    int exponent,
    int sign,
  ) {
    final prefixUi = sign < 0 ? '−' : '';
    final prefixRaw = sign < 0 ? '-' : '';
    final lead = digits[0];
    final restEnd = math.min(7, digits.length);
    final rest = digits.substring(1, restEnd).replaceFirst(RegExp(r'0+$'), '');
    final mant = rest.isNotEmpty ? '$lead.$rest' : lead;
    final expSign = exponent >= 0 ? '+' : '';
    return (
      text: '$prefixUi$mant × 10${toSuperscript(exponent)}',
      raw: '$prefixRaw${mant}e$expSign$exponent',
    );
  }

  static BigInt _pow10(int n) => BigInt.from(10).pow(n);

  static CalcValue _formatDecimalValue(
    int sign,
    BigInt coeff,
    int exp10, {
    bool allowHint = true,
  }) {
    if (coeff == BigInt.zero) {
      return const CalcValue(raw: '0', formatted: '0', sign: 1, exact: true);
    }

    final s = coeff.toString();
    final decimalPos = s.length + exp10;
    final signUi = sign < 0 ? '−' : '';
    final signRaw = sign < 0 ? '-' : '';

    if (exp10 >= 0) {
      final totalDigits = s.length + exp10;
      if (totalDigits <= maxFormattedIntDigits) {
        final full = s + ('0' * exp10);
        final formatted = signUi + addCommas(full);
        final hint = allowHint && totalDigits > 12
            ? _scientific(s, decimalPos - 1, sign).text
            : null;
        return CalcValue(
          raw: signRaw + full,
          formatted: formatted,
          note: hint,
          sign: sign,
          exact: true,
        );
      } else {
        final sci = _scientific(s, decimalPos - 1, sign);
        return CalcValue(
          raw: sci.raw,
          formatted: sci.text,
          note: '${addCommas(totalDigits.toString())} digits',
          sign: sign,
          exact: true,
        );
      }
    }

    if (decimalPos > 0) {
      final intPart = s.substring(0, decimalPos);
      final fracPart = s.substring(decimalPos).replaceFirst(RegExp(r'0+$'), '');
      if (intPart.length + fracPart.length <= maxFormattedDecDigits) {
        final raw =
            '$signRaw$intPart${fracPart.isNotEmpty ? '.$fracPart' : ''}';
        final formatted =
            '$signUi${addCommas(intPart)}${fracPart.isNotEmpty ? '.$fracPart' : ''}';
        final hint = allowHint && intPart.length > 12
            ? _scientific(s, decimalPos - 1, sign).text
            : null;
        return CalcValue(
          raw: raw,
          formatted: formatted,
          note: hint,
          sign: sign,
          exact: true,
        );
      }
    } else {
      final leadingZeros = -decimalPos;
      if (leadingZeros + s.length <= maxFormattedDecDigits) {
        final fracPart = (('0' * leadingZeros) + s).replaceFirst(
          RegExp(r'0+$'),
          '',
        );
        final raw = '${signRaw}0.$fracPart';
        final formatted = '${signUi}0.$fracPart';
        final hint = allowHint && leadingZeros >= 5
            ? _scientific(s, decimalPos - 1, sign).text
            : null;
        return CalcValue(
          raw: raw,
          formatted: formatted,
          note: hint,
          sign: sign,
          exact: true,
        );
      }
    }

    final sci = _scientific(s, decimalPos - 1, sign);
    return CalcValue(
      raw: sci.raw,
      formatted: sci.text,
      note: allowHint ? 'Scientific notation' : null,
      sign: sign,
      exact: true,
    );
  }

  static ({BigInt root, bool exact}) bigintNthRoot(BigInt value, int n) {
    if (value == BigInt.zero) return (root: BigInt.zero, exact: true);
    if (value == BigInt.one) return (root: BigInt.one, exact: true);

    final bits = value.bitLength;
    final nBig = BigInt.from(n);
    final nMinus1 = BigInt.from(n - 1);
    var x = BigInt.one << ((bits + n - 1) ~/ n);

    while (true) {
      final xPow = x.pow(n - 1);
      final next = (nMinus1 * x + value ~/ xPow) ~/ nBig;
      if (next >= x) break;
      x = next;
    }

    while ((x + BigInt.one).pow(n) <= value) {
      x += BigInt.one;
    }
    while (x.pow(n) > value) {
      x -= BigInt.one;
    }

    return (root: x, exact: x.pow(n) == value);
  }

  static CalcValue computePower(ParsedDecimal parsed, int power) {
    if (parsed.isZero) {
      return const CalcValue(
        raw: '0',
        formatted: '0',
        sign: 1,
        exact: true,
        absNumeric: 0,
      );
    }

    final sign = power.isEven ? 1 : parsed.sign;
    final coeff = parsed.coeff;

    if (parsed.isExactBig && coeff != null && parsed.coeffDigits * power <= 750) {
      final resCoeff = coeff.pow(power);
      final resExp = parsed.exp10 * power;
      final out = _formatDecimalValue(sign, resCoeff, resExp);
      return CalcValue(
        raw: out.raw,
        formatted: out.formatted,
        note: out.note,
        sign: sign,
        exact: true,
        absNumeric: math.pow(parsed.absNumeric, power).toDouble(),
      );
    }

    final headLen = math.min(15, parsed.coeffStr.length);
    final head = double.parse(parsed.coeffStr.substring(0, headLen));
    final log10Base =
        _log10(head) + (parsed.coeffStr.length - headLen) + parsed.exp10;
    final log10Pow = log10Base * power;
    final expFloor = log10Pow.floor();
    final mantNum = math.pow(10, log10Pow - expFloor).toDouble();
    final digits = _mantissaDigits(mantNum);
    final sci = _scientific(digits, expFloor, sign);
    return CalcValue(
      raw: sci.raw,
      formatted: sci.text,
      note: 'Approx. scientific',
      sign: sign,
      exact: false,
      absNumeric: log10Pow > 308
          ? double.infinity
          : (log10Pow < -308 ? 0 : math.pow(10, log10Pow).toDouble()),
    );
  }

  static String _mantissaDigits(double mantNum) {
    final cleaned = mantNum
        .toStringAsFixed(6)
        .replaceAll('.', '')
        .replaceFirst(RegExp(r'0+$'), '');
    return cleaned.isEmpty ? '1' : cleaned;
  }

  static CalcValue computeRoot(
    ParsedDecimal parsed,
    int k, {
    int maxDecimals = rootDecimalPrecision,
  }) {
    if (parsed.isZero) {
      return const CalcValue(
        raw: '0',
        formatted: '0',
        sign: 1,
        exact: true,
        imaginary: false,
        absNumeric: 0,
      );
    }

    final imaginary = k == 2 && parsed.sign < 0;
    final rootSign = (k == 3 && parsed.sign < 0) ? -1 : 1;

    CalcValue wrapImaginary(CalcValue out, {bool wrapParens = false}) {
      if (!imaginary) return out;
      final fmt = wrapParens ? '(${out.formatted})i' : '${out.formatted}i';
      return CalcValue(
        raw: '${out.raw}i',
        formatted: fmt,
        note: out.note,
        sign: rootSign,
        exact: out.exact,
        imaginary: true,
        absNumeric: out.absNumeric,
      );
    }

    final coeff = parsed.coeff;
    if (parsed.isExactBig &&
        coeff != null &&
        parsed.exp10.abs() <= 1000 &&
        parsed.coeffDigits <= 200) {
      final rem = ((parsed.exp10 % k) + k) % k;
      final adjExp = parsed.exp10 - rem;
      final adjCoeff = coeff * _pow10(rem);
      final check = bigintNthRoot(adjCoeff, k);

      if (check.exact) {
        final rootExp = adjExp ~/ k;
        final out = _formatDecimalValue(rootSign, check.root, rootExp);
        final absNum = _computeAbsNumeric(check.root.toString(), rootExp);
        return wrapImaginary(
          CalcValue(
            raw: out.raw,
            formatted: out.formatted,
            note: out.note,
            sign: rootSign,
            exact: true,
            absNumeric: absNum,
          ),
          wrapParens: out.formatted.contains('×'),
        );
      }

      // Compute rounded decimal approximation via scaled BigInt root.
      final rootExp = adjExp ~/ k;
      final targetExp = -(maxDecimals + 1);
      final shift = rootExp - targetExp;
      final headLen = math.min(15, parsed.coeffStr.length);
      final head = double.parse(parsed.coeffStr.substring(0, headLen));
      final log10Base =
          _log10(head) + (parsed.coeffStr.length - headLen) + parsed.exp10;
      final approxLogRoot = log10Base / k;

      if (shift >= 0 &&
          shift * k + adjCoeff.toString().length <= 280 &&
          approxLogRoot < 40 &&
          approxLogRoot > -8) {
        final scaled = adjCoeff * _pow10(shift * k);
        final rawRoot = bigintNthRoot(scaled, k).root;
        final rounded = (rawRoot + BigInt.from(5)) ~/ BigInt.from(10);
        var rStr = rounded.toString();
        var rExp = -maxDecimals;
        while (rStr.length > 1 && rStr.endsWith('0')) {
          rStr = rStr.substring(0, rStr.length - 1);
          rExp += 1;
        }
        final out = _formatDecimalValue(rootSign, BigInt.parse(rStr), rExp);
        final absNum = math.pow(10, approxLogRoot).toDouble();
        return wrapImaginary(
          CalcValue(
            raw: out.raw,
            formatted: '≈ ${out.formatted}',
            note: out.note,
            sign: rootSign,
            exact: false,
            absNumeric: absNum,
          ),
        );
      }
    }

    final headLen = math.min(15, parsed.coeffStr.length);
    final head = double.parse(parsed.coeffStr.substring(0, headLen));
    final log10Base =
        _log10(head) + (parsed.coeffStr.length - headLen) + parsed.exp10;
    final log10Root = log10Base / k;
    final expFloor = log10Root.floor();
    final mantNum = math.pow(10, log10Root - expFloor).toDouble();
    final digits = _mantissaDigits(mantNum);
    final sci = _scientific(digits, expFloor, rootSign);
    final displayText = imaginary ? '≈ (${sci.text})i' : '≈ ${sci.text}';
    return CalcValue(
      raw: imaginary ? '${sci.raw}i' : sci.raw,
      formatted: displayText,
      note: 'Approx. scientific',
      sign: rootSign,
      exact: false,
      imaginary: imaginary,
      absNumeric: log10Root > 308
          ? double.infinity
          : (log10Root < -308 ? 0 : math.pow(10, log10Root).toDouble()),
    );
  }

  static String stepDecimal(String raw, int delta) {
    final parsed = parseDecimal(raw);
    if (!parsed.isValid) return delta.toString();
    final coeff = parsed.coeff;
    if (!parsed.isExactBig || coeff == null || parsed.exp10.abs() > 60) {
      final next = (parsed.sign * parsed.absNumeric) + delta;
      if (!next.isFinite) return raw;
      if (next == next.roundToDouble()) return next.toInt().toString();
      return next.toString();
    }

    var valBig = parsed.sign < 0 ? -coeff : coeff;
    var exp = parsed.exp10;
    var deltaBig = BigInt.from(delta);

    if (exp > 0) {
      valBig *= _pow10(exp);
      exp = 0;
    } else if (exp < 0) {
      deltaBig *= _pow10(-exp);
    }

    final sum = valBig + deltaBig;
    if (sum == BigInt.zero) return '0';
    final sumSign = sum < BigInt.zero ? -1 : 1;
    final sumAbs = sum < BigInt.zero ? -sum : sum;
    return _formatDecimalValue(sumSign, sumAbs, exp, allowHint: false).raw;
  }

  static String toggleSign(String raw) {
    final trimmed = raw.trim();
    if (trimmed.isEmpty) return '-';
    if (trimmed.startsWith('-')) return trimmed.substring(1);
    if (trimmed.startsWith('+')) return '-${trimmed.substring(1)}';
    return '-$trimmed';
  }
}
