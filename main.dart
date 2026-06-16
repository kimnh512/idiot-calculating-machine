import 'dart:math';
import 'package:flutter/material.dart';

void main() {
  runApp(const CalculatorApp());
}

class CalculatorApp extends StatelessWidget {
  const CalculatorApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: '계산기',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(brightness: Brightness.dark),
      home: const CalculatorPage(),
    );
  }
}

class CalculatorPage extends StatefulWidget {
  const CalculatorPage({super.key});

  @override
  State<CalculatorPage> createState() => _CalculatorPageState();
}

class _CalculatorPageState extends State<CalculatorPage> {
  final Random _random = Random();

  // 연산자는 화면 표시용 기호를 그대로 보관한다.
  static const String _ops = '+−×÷';

  String _current = ''; // 입력 중인 수식
  String _history = ''; // 위쪽 작은 글씨(완성된 식)
  String _result = '0'; // 아래쪽 큰 글씨(결과)
  bool _justEvaluated = false;

  // ---------- 핵심: 결과를 ±_errorRate 비율 안에서 랜덤하게 틀어준다 ----------
  static const double _errorRate = 0.005; // 0.5% (값만 바꾸면 오차 폭 조절)

  double _randomize(double real) {
    final factor = 1 + (_random.nextDouble() * 2 - 1) * _errorRate; // 0.995 ~ 1.005
    return real * factor;
  }

  // ---------- 수식 계산기 (사칙연산, 우선순위 처리) ----------
  double _eval(String expr) {
    final s = expr.replaceAll('×', '*').replaceAll('÷', '/').replaceAll('−', '-');
    final tokens = _tokenize(s);

    // shunting-yard
    final output = <String>[];
    final opStack = <String>[];
    const prec = {'+': 1, '-': 1, '*': 2, '/': 2};

    for (final t in tokens) {
      if (double.tryParse(t) != null) {
        output.add(t);
      } else if (prec.containsKey(t)) {
        while (opStack.isNotEmpty && prec[opStack.last]! >= prec[t]!) {
          output.add(opStack.removeLast());
        }
        opStack.add(t);
      }
    }
    while (opStack.isNotEmpty) {
      output.add(opStack.removeLast());
    }

    final stack = <double>[];
    for (final t in output) {
      final v = double.tryParse(t);
      if (v != null) {
        stack.add(v);
      } else {
        if (stack.length < 2) continue;
        final b = stack.removeLast();
        final a = stack.removeLast();
        switch (t) {
          case '+':
            stack.add(a + b);
            break;
          case '-':
            stack.add(a - b);
            break;
          case '*':
            stack.add(a * b);
            break;
          case '/':
            stack.add(b == 0 ? double.nan : a / b);
            break;
        }
      }
    }
    return stack.isEmpty ? 0 : stack.last;
  }

  List<String> _tokenize(String s) {
    final tokens = <String>[];
    var num = '';
    for (int i = 0; i < s.length; i++) {
      final c = s[i];
      if (RegExp(r'[0-9.]').hasMatch(c)) {
        num += c;
      } else if ('+-*/'.contains(c)) {
        // 단항 마이너스 처리(식 맨 앞 또는 연산자 뒤의 '-')
        final unary = c == '-' &&
            num.isEmpty &&
            (tokens.isEmpty || '+-*/'.contains(tokens.last));
        if (unary) {
          num += c;
        } else {
          if (num.isNotEmpty) {
            tokens.add(num);
            num = '';
          }
          tokens.add(c);
        }
      }
    }
    if (num.isNotEmpty) tokens.add(num);
    return tokens;
  }

  // ---------- 출력 포맷 ----------
  String _format(double v) {
    if (v.isNaN || v.isInfinite) return '오류';
    final r = (v * 10000).round() / 10000;
    String s = (r == r.roundToDouble()) ? r.toInt().toString() : r.toString();
    return _addCommas(s);
  }

  String _addCommas(String s) {
    bool neg = s.startsWith('-');
    if (neg) s = s.substring(1);
    final parts = s.split('.');
    final intPart = parts[0];
    final buf = StringBuffer();
    for (int i = 0; i < intPart.length; i++) {
      if (i > 0 && (intPart.length - i) % 3 == 0) buf.write(',');
      buf.write(intPart[i]);
    }
    var out = buf.toString();
    if (parts.length > 1) out += '.${parts[1]}';
    return neg ? '-$out' : out;
  }

  String _formatExpr(String expr) {
    return expr.replaceAllMapped(
      RegExp(r'\d+(\.\d+)?'),
      (m) => _addCommas(m.group(0)!),
    );
  }

  String _trim(double v) =>
      v == v.roundToDouble() ? v.toInt().toString() : v.toString();

  // ---------- 버튼 동작 ----------
  void _onDigit(String d) {
    setState(() {
      if (_justEvaluated) {
        _current = '';
        _result = '0';
        _justEvaluated = false;
      }
      _current += d;
      _history = '';
    });
  }

  void _onOperator(String op) {
    setState(() {
      if (_justEvaluated) {
        _current = _result.replaceAll(',', '');
        _justEvaluated = false;
      }
      if (_current.isEmpty) return;
      final last = _current[_current.length - 1];
      if (_ops.contains(last)) {
        _current = _current.substring(0, _current.length - 1) + op;
      } else {
        _current += op;
      }
      _history = '';
    });
  }

  void _onEquals() {
    if (_current.isEmpty) return;
    final real = _eval(_current);
    final fake = _randomize(real);
    setState(() {
      _history = _formatExpr(_current);
      _result = _format(fake);
      _justEvaluated = true;
    });
  }

  void _onClear() {
    setState(() {
      _current = '';
      _history = '';
      _result = '0';
      _justEvaluated = false;
    });
  }

  void _onBackspace() {
    setState(() {
      if (_justEvaluated) return;
      if (_current.isNotEmpty) {
        _current = _current.substring(0, _current.length - 1);
      }
    });
  }

  void _onToggleSign() {
    setState(() {
      final match = RegExp(r'(\d+\.?\d*)$').firstMatch(_current);
      if (match == null) return;
      final start = match.start;
      final numStr = match.group(0)!;
      if (start > 0 &&
          _current[start - 1] == '−' &&
          (start - 1 == 0 || _ops.contains(_current[start - 2]))) {
        _current = _current.substring(0, start - 1) + numStr;
      } else {
        _current = '${_current.substring(0, start)}−$numStr';
      }
    });
  }

  void _onPercent() {
    setState(() {
      final match = RegExp(r'(\d+\.?\d*)$').firstMatch(_current);
      if (match == null) return;
      final numStr = match.group(0)!;
      final val = double.parse(numStr) / 100;
      _current = _current.substring(0, match.start) + _trim(val);
    });
  }

  void _onDot() {
    setState(() {
      if (_justEvaluated) {
        _current = '';
        _justEvaluated = false;
      }
      final match = RegExp(r'(\d*\.?\d*)$').firstMatch(_current);
      final lastNum = match?.group(0) ?? '';
      if (lastNum.contains('.')) return;
      if (_current.isEmpty || _ops.contains(_current[_current.length - 1])) {
        _current += '0.';
      } else {
        _current += '.';
      }
    });
  }

  // ---------- UI ----------
  @override
  Widget build(BuildContext context) {
    const orange = Color(0xFFFF9F0A);
    const lightGray = Color(0xFFA5A5A5);

    final bigText =
        _justEvaluated ? _result : (_current.isEmpty ? '0' : _formatExpr(_current));

    return Scaffold(
      backgroundColor: Colors.black,
      body: SafeArea(
        child: Column(
          children: [
            Expanded(
              child: Container(
                alignment: Alignment.bottomRight,
                padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 8),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.end,
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    if (_history.isNotEmpty)
                      Text(
                        _history,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(color: Colors.grey, fontSize: 28),
                      ),
                    const SizedBox(height: 8),
                    FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Text(
                        bigText,
                        maxLines: 1,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 72,
                          fontWeight: FontWeight.w300,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(6),
              child: Column(
                children: [
                  Row(children: [
                    _btn(icon: Icons.backspace_outlined, bg: lightGray, fg: Colors.black, onTap: _onBackspace),
                    _btn(label: 'AC', bg: lightGray, fg: Colors.black, onTap: _onClear),
                    _btn(label: '%', bg: lightGray, fg: Colors.black, onTap: _onPercent),
                    _btn(label: '÷', bg: orange, onTap: () => _onOperator('÷')),
                  ]),
                  Row(children: [
                    _btn(label: '7', onTap: () => _onDigit('7')),
                    _btn(label: '8', onTap: () => _onDigit('8')),
                    _btn(label: '9', onTap: () => _onDigit('9')),
                    _btn(label: '×', bg: orange, onTap: () => _onOperator('×')),
                  ]),
                  Row(children: [
                    _btn(label: '4', onTap: () => _onDigit('4')),
                    _btn(label: '5', onTap: () => _onDigit('5')),
                    _btn(label: '6', onTap: () => _onDigit('6')),
                    _btn(label: '−', bg: orange, onTap: () => _onOperator('−')),
                  ]),
                  Row(children: [
                    _btn(label: '1', onTap: () => _onDigit('1')),
                    _btn(label: '2', onTap: () => _onDigit('2')),
                    _btn(label: '3', onTap: () => _onDigit('3')),
                    _btn(label: '+', bg: orange, onTap: () => _onOperator('+')),
                  ]),
                  Row(children: [
                    _btn(label: '±', onTap: _onToggleSign),
                    _btn(label: '0', onTap: () => _onDigit('0')),
                    _btn(label: '.', onTap: _onDot),
                    _btn(label: '=', bg: orange, onTap: _onEquals),
                  ]),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _btn({
    String? label,
    IconData? icon,
    Color? bg,
    Color? fg,
    VoidCallback? onTap,
  }) {
    return Expanded(
      child: Padding(
        padding: const EdgeInsets.all(6),
        child: AspectRatio(
          aspectRatio: 1,
          child: Material(
            color: bg ?? const Color(0xFF333333),
            shape: const CircleBorder(),
            child: InkWell(
              customBorder: const CircleBorder(),
              onTap: onTap,
              child: Center(
                child: icon != null
                    ? Icon(icon, color: fg ?? Colors.white, size: 28)
                    : Text(
                        label ?? '',
                        style: TextStyle(
                          color: fg ?? Colors.white,
                          fontSize: 32,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
