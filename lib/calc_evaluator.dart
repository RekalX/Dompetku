class CalcPadState {
  const CalcPadState({this.expression = ''});

  final String expression;

  static const int _maxDigitsPerOperand = 13;

  bool get hasOperator =>
      expression.contains('+') ||
      (expression.length > 1 && expression.substring(1).contains('-'));

  int evaluate() {
    if (expression.isEmpty) return 0;
    var total = 0;
    var sign = 1;
    final buf = StringBuffer();

    void flush() {
      if (buf.isEmpty) return;
      final parsed = int.tryParse(buf.toString()) ?? 0;
      total += sign * parsed;
      buf.clear();
    }

    for (var i = 0; i < expression.length; i++) {
      final ch = expression[i];
      if (ch == '+') {
        flush();
        sign = 1;
      } else if (ch == '-') {
        flush();
        sign = -1;
      } else if (ch.codeUnitAt(0) >= 48 && ch.codeUnitAt(0) <= 57) {
        buf.write(ch);
      }
    }
    flush();
    return total < 0 ? 0 : total;
  }

  String formattedExpression() {
    if (expression.isEmpty) return '0';
    final out = StringBuffer();
    final numBuf = StringBuffer();

    void flushNum() {
      if (numBuf.isEmpty) return;
      final raw = numBuf.toString();
      for (var i = 0; i < raw.length; i++) {
        if (i > 0 && (raw.length - i) % 3 == 0) {
          out.write('.');
        }
        out.write(raw[i]);
      }
      numBuf.clear();
    }

    for (var i = 0; i < expression.length; i++) {
      final ch = expression[i];
      if (ch == '+' || ch == '-') {
        flushNum();
        out.write(' $ch ');
      } else {
        numBuf.write(ch);
      }
    }
    flushNum();
    return out.toString();
  }

  CalcPadState appendDigits(String digits) {
    final currentOperand = _lastOperand(expression);
    if (currentOperand.isEmpty && (digits == '0' || digits == '000')) {
      return this;
    }
    if (currentOperand.length + digits.length > _maxDigitsPerOperand) {
      return this;
    }
    return CalcPadState(expression: '$expression$digits');
  }

  CalcPadState appendOperator(String op) {
    if (op != '+' && op != '-') return this;
    if (expression.isEmpty) return this;
    final last = expression[expression.length - 1];
    if (last == '+' || last == '-') {
      return CalcPadState(
        expression: '${expression.substring(0, expression.length - 1)}$op',
      );
    }
    return CalcPadState(expression: '$expression$op');
  }

  CalcPadState backspace() {
    if (expression.isEmpty) return this;
    return CalcPadState(
      expression: expression.substring(0, expression.length - 1),
    );
  }

  CalcPadState clear() => const CalcPadState();

  CalcPadState commitEquals() {
    final result = evaluate();
    if (result <= 0) return const CalcPadState();
    return CalcPadState(expression: result.toString());
  }

  static String _lastOperand(String expr) {
    final plusIdx = expr.lastIndexOf('+');
    final minusIdx = expr.lastIndexOf('-');
    final split = plusIdx > minusIdx ? plusIdx : minusIdx;
    if (split < 0) return expr;
    return expr.substring(split + 1);
  }
}
