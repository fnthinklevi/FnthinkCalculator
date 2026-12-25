import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../app/app_scope.dart';
import '../../../core/math/rational.dart';
import '../../../core/utils/duration_calc.dart';
import '../../../core/utils/time_math.dart';
import '../../../theme/motion.dart';
import '../../../theme/tokens.dart';
import '../../../widgets/calc_key.dart';
import '../../../widgets/motion.dart';
import 'time_history.dart';
import 'time_widgets.dart';

enum _TimeSegment { hours, minutes, seconds }

class _ExprToken {
  _ExprToken.duration(BigRational seconds)
    : operand = TimeDurationOperand(seconds),
      displayText = null;

  _ExprToken.scalar(BigRational value, this.displayText)
    : operand = TimeScalarOperand(value);

  final TimeOperand operand;
  final String? displayText;

  bool get isScalar => operand is TimeScalarOperand;
  BigRational get seconds => (operand as TimeDurationOperand).seconds;
  BigRational get scalar => (operand as TimeScalarOperand).value;
}

class _ExpressionOffsets {
  _ExpressionOffsets({
    required this.text,
    required this.operandStarts,
    required this.operandEnds,
    required this.operatorStarts,
    required this.operatorEnds,
  });

  final String text;
  final List<int> operandStarts;
  final List<int> operandEnds;
  final List<int> operatorStarts;
  final List<int> operatorEnds;
}

class TimeCalculationView extends StatelessWidget {
  const TimeCalculationView({super.key, this.historyStore});

  final TimeHistoryStore? historyStore;

  @override
  Widget build(BuildContext context) =>
      _DurationArithmeticView(historyStore: historyStore);
}

class _DurationArithmeticView extends StatefulWidget {
  const _DurationArithmeticView({this.historyStore});

  final TimeHistoryStore? historyStore;

  @override
  State<_DurationArithmeticView> createState() =>
      _DurationArithmeticViewState();
}

class _DurationArithmeticViewState extends State<_DurationArithmeticView> {
  final List<_ExprToken> _operands = [];
  final List<TimeOperator> _operators = [];
  int? _result;
  bool _showResult = false;
  bool _negative = false;
  bool _carryToDays = false;

  _TimeSegment _active = _TimeSegment.hours;
  String _buffer = '';
  int _hours = 0;
  int _minutes = 0;
  int _seconds = 0;
  String _scalarBuffer = '';
  String? _error;
  TimeHistoryStore? _historyStore;
  List<TimeHistoryEntry> _history = [];

  bool _exprEditing = false;
  int? _editOperandIndex;
  int? _editOperatorIndex;
  int _gapIndex = 0;
  bool _scalarFresh = false;
  final ScrollController _exprScrollController = ScrollController();

  @override
  void initState() {
    super.initState();
    final provided = widget.historyStore;
    if (provided != null) {
      _historyStore = provided;
      _history = provided.load();
    } else {
      unawaited(_loadHistoryStore());
    }
  }

  @override
  void dispose() {
    _exprScrollController.dispose();
    super.dispose();
  }

  Future<void> _loadHistoryStore() async {
    final store = await defaultTimeHistoryStore();
    if (!mounted) return;
    final loaded = store.load();
    setState(() {
      _historyStore = store;
      if (_history.isEmpty) {
        _history = loaded;
      } else {
        unawaited(store.save(_history));
      }
    });
  }

  bool get _isScalarEntry {
    if (_error != null || _showResult) return false;
    if (_exprEditing) {
      final operandIndex = _editOperandIndex;
      if (operandIndex != null) return _slotIsScalar(operandIndex);
      final operatorIndex = _editOperatorIndex;
      if (operatorIndex != null) return _slotIsScalar(operatorIndex + 1);
      return _gapExpectsScalar(_gapIndex);
    }
    return _operators.isNotEmpty && isTimeScalarOperator(_operators.last);
  }

  bool _slotIsScalar(int operandIndex) {
    if (operandIndex <= 0 || operandIndex - 1 >= _operators.length) {
      return false;
    }
    return isTimeScalarOperator(_operators[operandIndex - 1]);
  }

  bool _gapExpectsScalar(int gap) {
    if (gap <= 0 || gap.isOdd) return false;
    final operatorIndex = gap ~/ 2 - 1;
    if (operatorIndex < 0 || operatorIndex >= _operators.length) return false;
    return isTimeScalarOperator(_operators[operatorIndex]);
  }

  bool get _isCurrentEntryEmpty =>
      _isScalarEntry ? _scalarBuffer.isEmpty : _buffer.isEmpty;

  int get _entrySeconds {
    final value = _hours * 3600 + _minutes * 60 + _seconds;
    return _negative ? -value : value;
  }

  String get _displayText {
    if (_error != null) return '—';
    if (_showResult && _carryToDays) {
      return formatDuration(_result!);
    }
    if (_showResult) {
      return formatDurationAccumulated(_result!);
    }
    if (_isScalarEntry) {
      return _scalarBuffer.isEmpty ? '0' : _scalarBuffer;
    }
    return formatDurationAccumulated(_entrySeconds);
  }

  String get _expressionText {
    if (_error != null) {
      return '${_expressionParts(includeCurrentEntry: false).join(' ')} =';
    }
    if (_showResult) {
      return '${_expressionParts(includeCurrentEntry: false).join(' ')} =';
    }
    if (_operands.isEmpty) return '时 : 分 : 秒';
    return _expressionParts(includeCurrentEntry: true).join(' ');
  }

  List<String> _expressionParts({required bool includeCurrentEntry}) {
    final parts = <String>[];
    for (var index = 0; index < _operands.length; index++) {
      final token = _operands[index];
      parts.add(
        token.isScalar
            ? token.displayText ?? '0'
            : formatDurationAccumulated(token.seconds.toBigInt().toInt()),
      );
      if (index < _operators.length) {
        parts.add(_operatorSymbol(_operators[index]));
      }
    }
    if (includeCurrentEntry &&
        _operators.isNotEmpty &&
        _operands.length == _operators.length) {
      if (_isScalarEntry) {
        if (_scalarBuffer.isNotEmpty) parts.add(_scalarBuffer);
      } else if (_buffer.isNotEmpty) {
        parts.add(formatDurationAccumulated(_entrySeconds));
      }
    }
    return parts;
  }

  String _operatorSymbol(TimeOperator operator) {
    return switch (operator) {
      TimeOperator.add => '+',
      TimeOperator.subtract => '−',
      TimeOperator.multiply => '×',
      TimeOperator.divide => '÷',
    };
  }

  String get _totalText {
    if (_error != null) return '—';
    if (_showResult && !_exprEditing) {
      return '共 ${formatDurationAccumulated(_result!)}';
    }
    final preview = _livePreviewSeconds;
    if (preview == null) return '共 —';
    return '共 ${formatDurationAccumulated(preview)}';
  }

  /// 上方「共 …」实时预览：包含正在输入的尾部；末尾未输入值的空挂运算符
  /// 暂不计入，避免按完 + 或 × 后显示 0 或倍数占位。
  int? get _livePreviewSeconds {
    if (_error != null) return null;
    if (_showResult) return _result;
    final operands = <TimeOperand>[
      for (final token in _operands) token.operand,
    ];
    final operators = List<TimeOperator>.of(_operators);
    if (!_exprEditing) {
      if (operators.isEmpty) {
        operands.add(TimeDurationOperand(BigRational.fromInt(_entrySeconds)));
      } else if (operands.length == operators.length) {
        final tailEmpty =
            _buffer.isEmpty && _scalarBuffer.isEmpty && !_negative;
        if (tailEmpty) {
          operators.removeLast();
        } else {
          operands.add(_editorToken(scalar: _isScalarEntry).operand);
        }
      }
    }
    if (operands.isEmpty) return null;
    final value = tryPreviewTimeExpression(
      operands: operands,
      operators: operators,
      maxAbsSeconds: BigInt.from(1000000000000),
    );
    return value?.toInt();
  }

  String get _displayMode {
    if (_error != null) return 'error';
    if (_showResult) return 'result';
    if (_isScalarEntry) return 'scalar';
    return 'input';
  }

  int get _activeValue => switch (_active) {
    _TimeSegment.hours => _hours,
    _TimeSegment.minutes => _minutes,
    _TimeSegment.seconds => _seconds,
  };

  String get _activeValueText => _activeValue.toString();

  void _setActiveValue(int value) {
    switch (_active) {
      case _TimeSegment.hours:
        _hours = value;
        break;
      case _TimeSegment.minutes:
        _minutes = value;
        break;
      case _TimeSegment.seconds:
        _seconds = value;
        break;
    }
  }

  void _normalizeSegments() {
    final total = _hours * 3600 + _minutes * 60 + _seconds;
    _hours = total ~/ 3600;
    _minutes = (total % 3600) ~/ 60;
    _seconds = total % 60;
  }

  void _resetEntry() {
    _hours = 0;
    _minutes = 0;
    _seconds = 0;
    _active = _TimeSegment.hours;
    _buffer = '';
    _negative = false;
    _scalarBuffer = '';
  }

  void _resetCalculation() {
    _resetEntry();
    _operands.clear();
    _operators.clear();
    _result = null;
    _showResult = false;
    _error = null;
    _exprEditing = false;
    _editOperandIndex = null;
    _editOperatorIndex = null;
    _gapIndex = 0;
    _scalarFresh = false;
  }

  void _resetStagingFields() {
    _hours = 0;
    _minutes = 0;
    _seconds = 0;
    _active = _TimeSegment.hours;
    _buffer = '';
    _negative = false;
    _scalarBuffer = '';
    _scalarFresh = false;
  }

  _ExprToken _editorToken({required bool scalar}) {
    if (scalar) {
      final text = _scalarBuffer.isEmpty ? '0' : _scalarBuffer;
      final value = BigRational.tryParse(text) ?? BigRational.zero;
      return _ExprToken.scalar(value, text);
    }
    return _ExprToken.duration(BigRational.fromInt(_entrySeconds));
  }

  _ExprToken _zeroTokenForOperator(TimeOperator operator) {
    return isTimeScalarOperator(operator)
        ? _ExprToken.scalar(BigRational.zero, '0')
        : _ExprToken.duration(BigRational.zero);
  }

  void _syncEditorToOperand(int index) {
    if (index < 0 || index >= _operands.length) return;
    _operands[index] = _editorToken(scalar: _slotIsScalar(index));
  }

  void _loadFieldsFromToken(_ExprToken token) {
    _buffer = '';
    _scalarFresh = true;
    if (token.isScalar) {
      _hours = 0;
      _minutes = 0;
      _seconds = 0;
      _negative = false;
      _scalarBuffer = token.displayText ?? '0';
    } else {
      final seconds = token.seconds.toBigInt().toInt();
      final abs = seconds.abs();
      _negative = seconds < 0;
      _hours = abs ~/ 3600;
      _minutes = (abs % 3600) ~/ 60;
      _seconds = abs % 60;
      _scalarBuffer = '';
      _active = _TimeSegment.hours;
    }
  }

  void _loadOperandToEditor(int index) {
    _loadFieldsFromToken(_operands[index]);
    _editOperandIndex = index;
    _editOperatorIndex = null;
    _gapIndex = 2 * index + 1;
  }

  void _selectOperatorForEdit(int index) {
    _editOperandIndex = null;
    _editOperatorIndex = index;
    _loadFieldsFromToken(_operands[index + 1]);
    _gapIndex = 2 * index;
  }

  void _selectGapForEdit(int gap) {
    _editOperandIndex = null;
    _editOperatorIndex = null;
    _gapIndex = gap.clamp(0, math.max(0, 2 * _operands.length - 1));
    _resetStagingFields();
  }

  void _enterExpressionEdit() {
    if (_exprEditing) return;
    final wasError = _error != null;
    if (!_showResult && !wasError) {
      if (_operands.isEmpty && _operators.isEmpty) return;
      if (_operands.length == _operators.length) {
        _appendCurrentOperand();
      }
    }
    _exprEditing = true;
    _showResult = false;
    _result = null;
    _error = null;
    _gapIndex = 2 * _operands.length - 1;
    _resetStagingFields();
  }

  void _exitExpressionEditToTail(TimeOperator operator) {
    _exprEditing = false;
    _editOperandIndex = null;
    _editOperatorIndex = null;
    _gapIndex = 0;
    _resetStagingFields();
    _operators.add(operator);
    _resetEntry();
  }

  /// 在已有操作数 [afterOperandIndex] 之后插入 (运算符, 新操作数) 对，
  /// 原后续操作数仍紧跟原运算符，类型不变。
  void _insertPairAfterOperand(
    int afterOperandIndex,
    TimeOperator operator,
    _ExprToken token,
  ) {
    _operators.insert(afterOperandIndex, operator);
    _operands.insert(afterOperandIndex + 1, token);
  }

  /// 自由间隙首次敲数字时把暂存项落入 _operands，并附着到该新项。
  int _materializeFreshOperandAtGap() {
    final gap = _gapIndex.clamp(
      0,
      _operands.isEmpty ? 0 : 2 * _operands.length - 1,
    );
    final scalar = _gapExpectsScalar(gap);
    final fresh = scalar
        ? _ExprToken.scalar(BigRational.zero, '0')
        : _ExprToken.duration(BigRational.zero);
    final keepActive = _active;
    final keepNegative = _negative;
    late final int insertedIndex;
    if (gap.isOdd) {
      final afterOperand = gap ~/ 2;
      _insertPairAfterOperand(afterOperand, TimeOperator.add, fresh);
      insertedIndex = afterOperand + 1;
    } else {
      insertedIndex = gap ~/ 2;
      final connector = insertedIndex == 0
          ? TimeOperator.add
          : _operators[insertedIndex - 1];
      _operands.insert(insertedIndex, fresh);
      _operators.insert(insertedIndex, connector);
    }
    _loadOperandToEditor(insertedIndex);
    if (!scalar) {
      _active = keepActive;
      _negative = keepNegative;
      _buffer = '';
    }
    return insertedIndex;
  }

  void _appendTimeDigit(String digit) {
    if (_buffer.isEmpty) {
      _buffer = '0';
    }
    if (_buffer == '0') {
      if (digit == '0') return;
      _buffer = digit;
    } else {
      final maxLength = _active == _TimeSegment.hours ? 5 : 2;
      if (_buffer.length >= maxLength) return;
      _buffer += digit;
    }
    _setActiveValue(int.tryParse(_buffer) ?? 0);
    _normalizeSegments();
    _buffer = _activeValueText;
  }

  void _backspaceTimeEntry() {
    if (_buffer.isEmpty) {
      _setActiveValue(0);
      _normalizeSegments();
      _buffer = _activeValueText;
      return;
    }
    final next = _buffer.substring(0, _buffer.length - 1);
    _buffer = next.isEmpty ? '0' : next;
    _setActiveValue(int.tryParse(_buffer) ?? 0);
    _normalizeSegments();
    _buffer = _activeValueText;
  }

  void _editAppendDigit(String digit) {
    if (_editOperandIndex == null && _editOperatorIndex != null) {
      _editOperandIndex = _editOperatorIndex! + 1;
      _editOperatorIndex = null;
      _scalarFresh = _slotIsScalar(_editOperandIndex!);
    }
    if (_editOperandIndex == null) {
      _materializeFreshOperandAtGap();
    }
    final index = _editOperandIndex!;
    if (_slotIsScalar(index)) {
      if (_scalarFresh) {
        _scalarBuffer = digit;
        _scalarFresh = false;
      } else {
        _appendScalarDigit(digit);
      }
    } else {
      _appendTimeDigit(digit);
    }
    _syncEditorToOperand(index);
  }

  void _editBackspace() {
    final operandIndex = _editOperandIndex;
    if (operandIndex != null) {
      if (_slotIsScalar(operandIndex)) {
        _scalarFresh = false;
        if (_scalarBuffer.isNotEmpty) {
          _scalarBuffer = _scalarBuffer.substring(0, _scalarBuffer.length - 1);
        }
      } else {
        _backspaceTimeEntry();
      }
      _syncEditorToOperand(operandIndex);
      return;
    }
    final operatorIndex = _editOperatorIndex;
    if (operatorIndex != null) {
      // 删除选中运算符连同其右侧操作数，剩余项前置运算符不变。
      _operators.removeAt(operatorIndex);
      _operands.removeAt(operatorIndex + 1);
      _selectGapForEdit(2 * operatorIndex + 1);
      return;
    }
    final gap = _gapIndex.clamp(
      0,
      _operands.isEmpty ? 0 : 2 * _operands.length - 1,
    );
    if (gap == 0) return;
    if (gap == 1) {
      _operands[0] = _ExprToken.duration(BigRational.zero);
      _selectGapForEdit(1);
      return;
    }
    final operandToRemove = gap ~/ 2;
    _operands.removeAt(operandToRemove);
    _operators.removeAt(operandToRemove - 1);
    _selectGapForEdit(2 * operandToRemove - 1);
  }

  void _editOperatorInEdit(TimeOperator operator) {
    final operandIndex = _editOperandIndex;
    if (operandIndex != null) {
      _syncEditorToOperand(operandIndex);
      if (operandIndex >= _operators.length) {
        _exitExpressionEditToTail(operator);
        return;
      }
      final oldScalar = _slotIsScalar(operandIndex + 1);
      final newScalar = isTimeScalarOperator(operator);
      _operators[operandIndex] = operator;
      if (oldScalar != newScalar) {
        _operands[operandIndex + 1] = _zeroTokenForOperator(operator);
      }
      _loadOperandToEditor(operandIndex + 1);
      return;
    }
    final operatorIndex = _editOperatorIndex;
    if (operatorIndex != null) {
      final oldScalar = _slotIsScalar(operatorIndex + 1);
      final newScalar = isTimeScalarOperator(operator);
      _operators[operatorIndex] = operator;
      if (oldScalar != newScalar) {
        _operands[operatorIndex + 1] = _zeroTokenForOperator(operator);
        _loadOperandToEditor(operatorIndex + 1);
      } else {
        _selectOperatorForEdit(operatorIndex);
      }
      return;
    }
    final gap = _gapIndex.clamp(
      0,
      _operands.isEmpty ? 0 : 2 * _operands.length - 1,
    );
    if (gap == 0) return;
    if (gap.isOdd) {
      if (gap == 2 * _operands.length - 1) {
        _exitExpressionEditToTail(operator);
        return;
      }
      final afterOperand = gap ~/ 2;
      _insertPairAfterOperand(
        afterOperand,
        operator,
        _zeroTokenForOperator(operator),
      );
      _loadOperandToEditor(afterOperand + 1);
      return;
    }
    final rightOperand = gap ~/ 2;
    final oldScalar = _slotIsScalar(rightOperand);
    final newScalar = isTimeScalarOperator(operator);
    _operators[rightOperand - 1] = operator;
    if (oldScalar != newScalar) {
      _operands[rightOperand] = _zeroTokenForOperator(operator);
    }
    _loadOperandToEditor(rightOperand);
  }

  void _colonOrDotInEdit() {
    if (_isScalarEntry) {
      if (_editOperandIndex == null && _editOperatorIndex == null) {
        _materializeFreshOperandAtGap();
        _scalarFresh = false;
      } else if (_editOperandIndex == null) {
        _editOperandIndex = _editOperatorIndex! + 1;
        _editOperatorIndex = null;
      }
      if (_scalarFresh) {
        if (!_scalarBuffer.contains('.')) {
          _scalarBuffer = _scalarBuffer.isEmpty ? '0.' : '$_scalarBuffer.';
        }
        _scalarFresh = false;
      } else {
        _appendScalarDot();
      }
      _syncEditorToOperand(_editOperandIndex!);
      return;
    }
    if (_editOperatorIndex != null) {
      _editOperandIndex = _editOperatorIndex! + 1;
      _editOperatorIndex = null;
    }
    _active = switch (_active) {
      _TimeSegment.hours => _TimeSegment.minutes,
      _TimeSegment.minutes => _TimeSegment.seconds,
      _TimeSegment.seconds => _TimeSegment.hours,
    };
    _buffer = '';
  }

  void _appendDigit(String digit) {
    setState(() {
      if (_exprEditing) {
        _editAppendDigit(digit);
        return;
      }
      if (_error != null || _showResult) {
        _resetCalculation();
      }
      if (_isScalarEntry) {
        _appendScalarDigit(digit);
        return;
      }
      _appendTimeDigit(digit);
    });
  }

  void _appendScalarDigit(String digit) {
    if (_scalarBuffer.length >= 12) return;
    if (_scalarBuffer.isEmpty) {
      _scalarBuffer = digit == '0' ? '0' : digit;
      return;
    }
    if (_scalarBuffer == '0') {
      if (digit == '0') return;
      _scalarBuffer = digit;
      return;
    }
    _scalarBuffer += digit;
  }

  void _appendDoubleZero() {
    _appendDigit('0');
    _appendDigit('0');
  }

  void _selectSegment(_TimeSegment segment) {
    if (_isScalarEntry) return;
    setState(() {
      if (_exprEditing) {
        final operatorIndex = _editOperatorIndex;
        if (operatorIndex != null) {
          _editOperandIndex = operatorIndex + 1;
          _editOperatorIndex = null;
          _scalarFresh = false;
        }
        _active = segment;
        _buffer = '';
        return;
      }
      if (_error != null || _showResult) {
        _resetCalculation();
      }
      _active = segment;
      _buffer = '';
    });
  }

  void _colonOrDotPressed() {
    setState(() {
      if (_exprEditing) {
        _colonOrDotInEdit();
        return;
      }
      if (_error != null || _showResult) {
        _resetCalculation();
      }
      if (_isScalarEntry) {
        _appendScalarDot();
        return;
      }
      _active = switch (_active) {
        _TimeSegment.hours => _TimeSegment.minutes,
        _TimeSegment.minutes => _TimeSegment.seconds,
        _TimeSegment.seconds => _TimeSegment.hours,
      };
      _buffer = '';
    });
  }

  void _appendScalarDot() {
    if (_scalarBuffer.contains('.') || _scalarBuffer.length >= 12) return;
    if (_scalarBuffer.isEmpty) {
      _scalarBuffer = '0.';
    } else {
      _scalarBuffer += '.';
    }
  }

  void _operatorPressed(TimeOperator operator) {
    setState(() {
      if (_exprEditing) {
        _editOperatorInEdit(operator);
        return;
      }
      if (_error != null) {
        _resetCalculation();
      }
      if (_showResult) {
        final base = _result!;
        _operands
          ..clear()
          ..add(_ExprToken.duration(BigRational.fromInt(base)));
        _operators
          ..clear()
          ..add(operator);
        _result = null;
        _showResult = false;
        _resetEntry();
        return;
      }
      if (_operators.isNotEmpty &&
          _operands.length == _operators.length &&
          _isCurrentEntryEmpty) {
        _operators[_operators.length - 1] = operator;
        _resetEntry();
        return;
      }
      _appendCurrentOperand();
      _operators.add(operator);
      _resetEntry();
    });
  }

  void _appendCurrentOperand() {
    if (_isScalarEntry) {
      final text = _scalarBuffer.isEmpty ? '0' : _scalarBuffer;
      final value = BigRational.tryParse(text) ?? BigRational.zero;
      _operands.add(_ExprToken.scalar(value, text));
      return;
    }
    _operands.add(_ExprToken.duration(BigRational.fromInt(_entrySeconds)));
  }

  void _equalsPressed() {
    if (_showResult ||
        _error != null ||
        _operands.isEmpty ||
        (!_exprEditing && _operators.isEmpty)) {
      return;
    }
    setState(() {
      if (!_exprEditing && _operands.length == _operators.length) {
        _appendCurrentOperand();
      }
      try {
        final seconds = evaluateTimeExpression(
          operands: [for (final token in _operands) token.operand],
          operators: List<TimeOperator>.of(_operators),
        );
        if (seconds.abs() > BigInt.from(1000000000000)) {
          throw const TimeMathException('结果过大');
        }
        _result = seconds.toInt();
        _showResult = true;
        _error = null;
        _exprEditing = false;
        _editOperandIndex = null;
        _editOperatorIndex = null;
        _scalarFresh = false;
        for (var i = 0; i < _operands.length; i++) {
          final token = _operands[i];
          final display = token.displayText;
          if (token.isScalar && display != null && display.endsWith('.')) {
            _operands[i] = _ExprToken.scalar(
              token.scalar,
              display.substring(0, display.length - 1),
            );
          }
        }
        _recordHistory(
          '${_expressionParts(includeCurrentEntry: false).join(' ')} =',
          formatDurationAccumulated(_result!),
        );
      } on TimeMathException catch (exception) {
        if (_exprEditing) {
          // 编辑态按 = 失败不锁死为报错页：定位除零项供立即修改。
          final culprit = _firstZeroDivisorIndex();
          if (culprit != null) {
            _loadOperandToEditor(culprit);
          }
          _error = null;
        } else {
          _result = null;
          _showResult = false;
          _error = exception.message;
        }
      }
      if (!_exprEditing) {
        _resetEntry();
      }
    });
  }

  int? _firstZeroDivisorIndex() {
    for (var i = 0; i < _operators.length; i++) {
      if (_operators[i] != TimeOperator.divide) continue;
      final right = _operands[i + 1];
      if (right.isScalar && right.scalar.isZero) return i + 1;
    }
    return null;
  }

  void _signPressed() {
    if (_isScalarEntry) return;
    setState(() {
      if (_exprEditing) {
        if (_editOperatorIndex != null) {
          _editOperandIndex = _editOperatorIndex! + 1;
          _editOperatorIndex = null;
        }
        _negative = !_negative;
        final attached = _editOperandIndex;
        if (attached != null) _syncEditorToOperand(attached);
        return;
      }
      if (_error != null || _showResult) {
        _resetCalculation();
      }
      _negative = !_negative;
    });
  }

  void _backspacePressed() {
    setState(() {
      if (_exprEditing) {
        _editBackspace();
        return;
      }
      if (_error != null) {
        _resetCalculation();
        return;
      }
      if (_showResult) {
        // 结果态退格不再整式清空：进入编辑态并删除最后一项及其连接运算符。
        _showResult = false;
        _result = null;
        _exprEditing = true;
        if (_operands.length > 1 && _operators.isNotEmpty) {
          _operands.removeLast();
          _operators.removeLast();
          _selectGapForEdit(2 * _operands.length - 1);
        } else {
          _operands.clear();
          _operators.clear();
          _selectGapForEdit(0);
        }
        return;
      }
      if (_isScalarEntry) {
        if (_scalarBuffer.isNotEmpty) {
          _scalarBuffer = _scalarBuffer.substring(0, _scalarBuffer.length - 1);
        }
        return;
      }
      _backspaceTimeEntry();
    });
  }

  void _clearPressed() {
    setState(_resetCalculation);
  }

  void _setCarryToDays(bool value) {
    if (_carryToDays == value) return;
    setState(() => _carryToDays = value);
  }

  void _recordHistory(String expression, String resultText) {
    final entry = TimeHistoryEntry(
      expression: expression,
      resultText: resultText,
      createdAt: DateTime.now(),
    );
    _history = [entry, ..._history].take(100).toList();
    unawaited(_historyStore?.save(_history));
  }

  Future<void> _openHistory() async {
    await showModalBottomSheet<void>(
      context: context,
      backgroundColor: CalcColors.keyBackground(context),
      builder: (sheetContext) => _TimeHistorySheet(
        entries: _history,
        onClear: () {
          setState(() => _history = []);
          unawaited(_historyStore?.save(const <TimeHistoryEntry>[]));
          Navigator.of(sheetContext).pop();
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final settings = AppScope.maybeOf(context);
    void press(VoidCallback action) {
      if (settings?.haptics ?? true) {
        HapticFeedback.lightImpact();
      }
      action();
    }

    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
          child: SegmentedTabs(
            labels: const ['进到日', '累计小时'],
            index: _carryToDays ? 0 : 1,
            onChanged: (index) => _setCarryToDays(index == 0),
            keyPrefix: 'duration-carry',
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 4),
          child: _displayCard(context),
        ),
        Expanded(child: _keypad(press)),
      ],
    );
  }

  Widget _displayCard(BuildContext context) {
    final secondary = CalcColors.secondaryText(context);
    return Container(
      key: const Key('duration-calc-card'),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: CalcColors.keyBackground(context),
        borderRadius: BorderRadius.circular(CalcRadius.card),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Text(
                _error != null
                    ? '错误'
                    : (_showResult && !_exprEditing
                          ? '结果'
                          : (_exprEditing &&
                                    _editOperandIndex == null &&
                                    _editOperatorIndex == null
                                ? '插入'
                                : (_isScalarEntry ? '倍数' : '输入'))),
                style: TextStyle(
                  fontSize: 15,
                  color: _error != null ? CalcColors.error : secondary,
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Align(
                  alignment: Alignment.centerRight,
                  child: _error != null
                      ? Text(
                          _error!,
                          key: const Key('duration-calc-error'),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontSize: 15,
                            color: CalcColors.error,
                          ),
                        )
                      : Text(
                          _totalText,
                          key: const Key('duration-calc-total-seconds'),
                          style: TextStyle(fontSize: 15, color: secondary),
                        ),
                ),
              ),
              const SizedBox(width: 4),
              Semantics(
                button: true,
                label: '时间计算历史',
                child: InkWell(
                  key: const Key('duration-history'),
                  borderRadius: BorderRadius.circular(8),
                  onTap: _openHistory,
                  child: Padding(
                    padding: const EdgeInsets.all(4),
                    child: Icon(Icons.history, size: 18, color: secondary),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 4),
          _expressionLine(context),
          const SizedBox(height: 2),
          SizedBox(
            height: 56,
            width: double.infinity,
            child: FittedBox(
              fit: BoxFit.scaleDown,
              alignment: Alignment.centerRight,
              child: FadeSlideIn(
                key: const ValueKey('duration-display-switch'),
                trigger: _displayMode,
                duration: CalcMotion.standard,
                scale: 0.98,
                child: _showResult || _isScalarEntry || _error != null
                    ? Text(
                        _displayText,
                        key: const Key('duration-calc-display'),
                        style: _displayStyle(context),
                      )
                    : _segmentDisplay(context),
              ),
            ),
          ),
        ],
      ),
    );
  }

  _ExpressionOffsets _expressionOffsets() {
    final buffer = StringBuffer();
    final operandStarts = <int>[];
    final operandEnds = <int>[];
    final operatorStarts = <int>[];
    final operatorEnds = <int>[];
    for (var i = 0; i < _operands.length; i++) {
      final token = _operands[i];
      operandStarts.add(buffer.length);
      buffer.write(
        token.isScalar
            ? (token.displayText ?? '0')
            : formatDurationAccumulated(token.seconds.toBigInt().toInt()),
      );
      operandEnds.add(buffer.length);
      if (i < _operators.length) {
        buffer.write(' ');
        operatorStarts.add(buffer.length);
        buffer.write(_operatorSymbol(_operators[i]));
        operatorEnds.add(buffer.length);
        buffer.write(' ');
      }
    }
    return _ExpressionOffsets(
      text: buffer.toString(),
      operandStarts: operandStarts,
      operandEnds: operandEnds,
      operatorStarts: operatorStarts,
      operatorEnds: operatorEnds,
    );
  }

  int _gapCharOffset(int gap, _ExpressionOffsets offsets) {
    if (gap <= 0) return 0;
    if (gap.isOdd) {
      final index = (gap ~/ 2).clamp(0, offsets.operandEnds.length - 1);
      return offsets.operandEnds[index];
    }
    final index = (gap ~/ 2 - 1).clamp(0, offsets.operatorEnds.length - 1);
    return offsets.operatorEnds[index];
  }

  int _caretCharOffsetFor(_ExpressionOffsets offsets) {
    final operandIndex = _editOperandIndex;
    if (operandIndex != null && operandIndex < offsets.operandEnds.length) {
      return offsets.operandEnds[operandIndex];
    }
    final operatorIndex = _editOperatorIndex;
    if (operatorIndex != null &&
        operatorIndex < offsets.operatorStarts.length) {
      return offsets.operatorStarts[operatorIndex];
    }
    final gap = _gapIndex.clamp(0, 2 * _operands.length - 1);
    return _gapCharOffset(gap, offsets);
  }

  List<InlineSpan> _expressionChildren(
    _ExpressionOffsets offsets,
    TextStyle baseStyle,
    TextStyle highlightStyle,
  ) {
    final text = offsets.text;
    final children = <InlineSpan>[];
    var cursor = 0;
    void addPlain(int to) {
      if (to > cursor) {
        children.add(
          TextSpan(text: text.substring(cursor, to), style: baseStyle),
        );
      }
      cursor = to;
    }

    for (var i = 0; i < offsets.operandStarts.length; i++) {
      addPlain(offsets.operandStarts[i]);
      children.add(
        TextSpan(
          text: text.substring(
            offsets.operandStarts[i],
            offsets.operandEnds[i],
          ),
          style: i == _editOperandIndex ? highlightStyle : baseStyle,
        ),
      );
      cursor = offsets.operandEnds[i];
      if (i < offsets.operatorStarts.length) {
        addPlain(offsets.operatorStarts[i]);
        children.add(
          TextSpan(
            text: text.substring(
              offsets.operatorStarts[i],
              offsets.operatorEnds[i],
            ),
            style: i == _editOperatorIndex ? highlightStyle : baseStyle,
          ),
        );
        cursor = offsets.operatorEnds[i];
      }
    }
    addPlain(text.length);
    return children;
  }

  void _applyExpressionTap(int position) {
    if (_operands.isEmpty) return;
    final offsets = _expressionOffsets();
    final pos = position.clamp(0, offsets.text.length);
    if (pos >= offsets.operandEnds.last) {
      _selectGapForEdit(2 * _operands.length - 1);
      return;
    }
    for (var i = 0; i < offsets.operandStarts.length; i++) {
      if (pos >= offsets.operandStarts[i] && pos < offsets.operandEnds[i]) {
        _loadOperandToEditor(i);
        return;
      }
    }
    for (var j = 0; j < offsets.operatorStarts.length; j++) {
      if (pos >= offsets.operatorStarts[j] && pos <= offsets.operatorEnds[j]) {
        _selectOperatorForEdit(j);
        return;
      }
    }
    var bestGap = 0;
    var bestDistance = 1 << 30;
    final maxGap = 2 * _operands.length - 1;
    for (var g = 0; g <= maxGap; g++) {
      final distance = (_gapCharOffset(g, offsets) - pos).abs();
      if (distance < bestDistance) {
        bestDistance = distance;
        bestGap = g;
      }
    }
    _selectGapForEdit(bestGap);
  }

  Widget _expressionLine(BuildContext context) {
    final hasFormula =
        _error != null ||
        _showResult ||
        _operands.isNotEmpty ||
        _operators.isNotEmpty;
    final secondary = CalcColors.secondaryText(context);
    final defaultTextStyle = DefaultTextStyle.of(context);
    final baseStyle = defaultTextStyle.style.merge(
      TextStyle(fontSize: 15, color: secondary, fontFeatures: CalcText.tabular),
    );
    final highlightStyle = baseStyle.copyWith(
      color: CalcColors.orange,
      fontWeight: FontWeight.w600,
    );
    final textScaler = MediaQuery.textScalerOf(context);

    final String text;
    final TextSpan rootSpan;
    _ExpressionOffsets? offsets;
    if (_exprEditing) {
      final built = _expressionOffsets();
      offsets = built;
      text = built.text;
      rootSpan = TextSpan(
        style: baseStyle,
        children: _expressionChildren(built, baseStyle, highlightStyle),
      );
    } else {
      text = _expressionText;
      rootSpan = TextSpan(style: baseStyle, text: text);
    }

    final painter = TextPainter(
      text: TextSpan(style: baseStyle, children: <InlineSpan>[rootSpan]),
      textDirection: TextDirection.ltr,
      maxLines: 1,
      textScaler: textScaler,
      textHeightBehavior: defaultTextStyle.textHeightBehavior,
    )..layout();
    final textWidth = painter.width;
    final rowHeight = painter.height;
    final showCaret = _exprEditing && hasFormula;
    final caretChar = offsets == null ? 0 : _caretCharOffsetFor(offsets);

    return LayoutBuilder(
      builder: (context, constraints) {
        final viewportWidth = constraints.maxWidth;
        final contentWidth = math.max(viewportWidth, textWidth + 8);
        final left = contentWidth - textWidth - 4;
        final caretLocal = painter.getOffsetForCaret(
          TextPosition(offset: caretChar.clamp(0, text.length)),
          Rect.zero,
        );
        final caretX = (left + caretLocal.dx).clamp(0.0, contentWidth - 4);

        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (!mounted || !_exprScrollController.hasClients) return;
          final position = _exprScrollController.position;
          final current = position.pixels;
          double target;
          if (showCaret) {
            final minVisible = current + 16;
            final maxVisible = current + position.viewportDimension - 16;
            if (caretX < minVisible) {
              target = caretX - 16;
            } else if (caretX > maxVisible) {
              target = caretX - position.viewportDimension + 16;
            } else {
              return;
            }
          } else {
            target = position.maxScrollExtent;
          }
          target = target.clamp(0.0, position.maxScrollExtent);
          if ((target - current).abs() > 0.5) {
            _exprScrollController.jumpTo(target);
          }
        });

        return GestureDetector(
          key: const Key('duration-calc-expression-tap'),
          behavior: HitTestBehavior.opaque,
          onTapDown: hasFormula
              ? (details) {
                  final scrollOffset = _exprScrollController.hasClients
                      ? _exprScrollController.offset
                      : 0.0;
                  final dx = (details.localPosition.dx + scrollOffset - left)
                      .clamp(0.0, textWidth);
                  final position = painter
                      .getPositionForOffset(
                        Offset(dx, details.localPosition.dy),
                      )
                      .offset
                      .clamp(0, text.length);
                  setState(() {
                    _enterExpressionEdit();
                    if (!_exprEditing) return;
                    _applyExpressionTap(position);
                  });
                }
              : null,
          child: SizedBox(
            width: viewportWidth,
            height: rowHeight,
            child: SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              controller: _exprScrollController,
              physics: const ClampingScrollPhysics(),
              child: SizedBox(
                width: contentWidth,
                height: rowHeight,
                child: Stack(
                  clipBehavior: Clip.hardEdge,
                  children: [
                    Positioned(
                      left: left,
                      top: 0,
                      child: SizedBox(
                        width: textWidth + 2,
                        height: rowHeight,
                        child: Text.rich(
                          rootSpan,
                          key: const Key('duration-calc-expression'),
                          maxLines: 1,
                          softWrap: false,
                          textScaler: textScaler,
                          textHeightBehavior:
                              defaultTextStyle.textHeightBehavior,
                        ),
                      ),
                    ),
                    if (showCaret)
                      Positioned(
                        left: caretX,
                        top: (rowHeight - 15 * 0.94) / 2,
                        child: IgnorePointer(
                          child: Container(
                            key: const Key('duration-expression-caret'),
                            width: 4,
                            height: 15 * 0.94,
                            color: CalcColors.orange,
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            ),
          ),
        );
      },
    );
  }

  TextStyle _displayStyle(BuildContext context) {
    return TextStyle(
      fontSize: 44,
      fontWeight: FontWeight.w600,
      fontFeatures: CalcText.tabular,
      color: Theme.of(context).colorScheme.onSurface,
    );
  }

  Widget _segmentDisplay(BuildContext context) {
    final baseColor = Theme.of(context).colorScheme.onSurface;
    final activeColor = CalcColors.orange;
    final baseStyle = _displayStyle(context);

    Widget part(_TimeSegment segment, String text, String label) {
      return Semantics(
        button: true,
        label: label,
        child: GestureDetector(
          key: Key('duration-display-${segment.name}'),
          behavior: HitTestBehavior.opaque,
          onTap: () => _selectSegment(segment),
          child: AnimatedDefaultTextStyle(
            duration: CalcMotion.resolve(context, CalcMotion.fast),
            curve: CalcMotion.enter,
            style: baseStyle.copyWith(
              color: _active == segment ? activeColor : baseColor,
            ),
            child: Text(text),
          ),
        ),
      );
    }

    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        if (_negative)
          Text('-', key: const Key('duration-display-sign'), style: baseStyle),
        part(_TimeSegment.hours, _hours.toString().padLeft(2, '0'), '小时'),
        Text(':', style: baseStyle),
        part(_TimeSegment.minutes, twoDigits(_minutes), '分钟'),
        Text(':', style: baseStyle),
        part(_TimeSegment.seconds, twoDigits(_seconds), '秒'),
      ],
    );
  }

  Widget _keypad(void Function(VoidCallback) press) {
    Widget key({
      required String id,
      String label = '',
      required String semantic,
      IconData? icon,
      bool operator = false,
      bool equals = false,
      bool enabled = true,
      required VoidCallback onTap,
    }) {
      return CalcKey(
        keyId: id,
        semanticLabel: semantic,
        label: label,
        icon: icon,
        isOperator: operator,
        isEquals: equals,
        enabled: enabled,
        onPressed: () => press(onTap),
      );
    }

    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 0, 12, 6),
      child: LayoutBuilder(
        builder: (context, constraints) {
          const gap = CalcSpacing.keyGap;
          final diameter = math
              .min(
                (constraints.maxWidth - gap * 3) / 4,
                (constraints.maxHeight - gap * 5) / 6,
              )
              .clamp(32.0, 82.0);

          Widget place({
            required Widget child,
            required int col,
            required int row,
            int colSpan = 1,
          }) {
            return Positioned(
              left: col * (diameter + gap),
              top: row * (diameter + gap),
              width: diameter * colSpan + gap * (colSpan - 1),
              height: diameter,
              child: child,
            );
          }

          return Center(
            child: SizedBox(
              width: diameter * 4 + gap * 3,
              height: diameter * 6 + gap * 5,
              child: Stack(
                children: [
                  place(
                    col: 0,
                    row: 0,
                    child: key(
                      id: 'duration-key-clear',
                      label: 'C',
                      semantic: '清空',
                      operator: true,
                      onTap: _clearPressed,
                    ),
                  ),
                  place(
                    col: 1,
                    row: 0,
                    child: key(
                      id: 'duration-key-00',
                      label: '00',
                      semantic: '双零',
                      onTap: _appendDoubleZero,
                    ),
                  ),
                  place(
                    col: 2,
                    row: 0,
                    child: key(
                      id: 'duration-key-sign',
                      label: '±',
                      semantic: '正负号',
                      operator: true,
                      enabled: !_isScalarEntry,
                      onTap: _signPressed,
                    ),
                  ),
                  place(
                    col: 3,
                    row: 0,
                    child: key(
                      id: 'duration-key-backspace',
                      semantic: '退格',
                      icon: Icons.backspace_outlined,
                      operator: true,
                      onTap: _backspacePressed,
                    ),
                  ),
                  for (var index = 0; index < 3; index++)
                    place(
                      col: index,
                      row: 1,
                      child: key(
                        id: 'duration-key-${7 + index}',
                        label: '${7 + index}',
                        semantic: '${7 + index}',
                        onTap: () => _appendDigit('${7 + index}'),
                      ),
                    ),
                  place(
                    col: 3,
                    row: 1,
                    child: key(
                      id: 'duration-key-multiply',
                      label: '×',
                      semantic: '乘',
                      operator: true,
                      onTap: () => _operatorPressed(TimeOperator.multiply),
                    ),
                  ),
                  for (var index = 0; index < 3; index++)
                    place(
                      col: index,
                      row: 2,
                      child: key(
                        id: 'duration-key-${4 + index}',
                        label: '${4 + index}',
                        semantic: '${4 + index}',
                        onTap: () => _appendDigit('${4 + index}'),
                      ),
                    ),
                  place(
                    col: 3,
                    row: 2,
                    child: key(
                      id: 'duration-key-divide',
                      label: '÷',
                      semantic: '除',
                      operator: true,
                      onTap: () => _operatorPressed(TimeOperator.divide),
                    ),
                  ),
                  for (var index = 0; index < 3; index++)
                    place(
                      col: index,
                      row: 3,
                      child: key(
                        id: 'duration-key-${1 + index}',
                        label: '${1 + index}',
                        semantic: '${1 + index}',
                        onTap: () => _appendDigit('${1 + index}'),
                      ),
                    ),
                  place(
                    col: 3,
                    row: 3,
                    child: key(
                      id: 'duration-key-add',
                      label: '+',
                      semantic: '加',
                      operator: true,
                      onTap: () => _operatorPressed(TimeOperator.add),
                    ),
                  ),
                  place(
                    col: 0,
                    row: 4,
                    colSpan: 2,
                    child: _WideZeroKey(
                      diameter: diameter,
                      onPressed: () => press(() => _appendDigit('0')),
                    ),
                  ),
                  place(
                    col: 2,
                    row: 4,
                    child: key(
                      id: 'duration-key-colon',
                      label: _isScalarEntry ? '.' : ':',
                      semantic: _isScalarEntry ? '小数点' : '冒号',
                      operator: true,
                      onTap: _colonOrDotPressed,
                    ),
                  ),
                  place(
                    col: 3,
                    row: 4,
                    child: key(
                      id: 'duration-key-subtract',
                      label: '−',
                      semantic: '减',
                      operator: true,
                      onTap: () => _operatorPressed(TimeOperator.subtract),
                    ),
                  ),
                  place(
                    col: 0,
                    row: 5,
                    colSpan: 4,
                    child: _WideEqualsKey(
                      diameter: diameter,
                      onPressed: () => press(_equalsPressed),
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}

class _WideZeroKey extends StatelessWidget {
  const _WideZeroKey({required this.diameter, required this.onPressed});

  final double diameter;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: '0',
      excludeSemantics: true,
      child: GestureDetector(
        key: const Key('duration-key-0'),
        behavior: HitTestBehavior.opaque,
        onTap: onPressed,
        child: Container(
          decoration: BoxDecoration(
            color: CalcColors.keyBackground(context),
            borderRadius: BorderRadius.circular(diameter / 2),
          ),
          alignment: Alignment.center,
          child: Text(
            '0',
            style: TextStyle(
              fontSize: CalcText.key,
              height: 1,
              color: Theme.of(context).colorScheme.onSurface,
              fontFeatures: CalcText.tabular,
            ),
          ),
        ),
      ),
    );
  }
}

class _WideEqualsKey extends StatelessWidget {
  const _WideEqualsKey({required this.diameter, required this.onPressed});

  final double diameter;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: '等于',
      excludeSemantics: true,
      child: GestureDetector(
        key: const Key('duration-key-equals'),
        behavior: HitTestBehavior.opaque,
        onTap: onPressed,
        child: Container(
          decoration: BoxDecoration(
            color: CalcColors.orange,
            borderRadius: BorderRadius.circular(diameter / 2),
          ),
          alignment: Alignment.center,
          child: Text(
            '=',
            style: TextStyle(
              fontSize: CalcText.key,
              height: 1,
              color: Colors.white,
              fontFeatures: CalcText.tabular,
            ),
          ),
        ),
      ),
    );
  }
}

class _TimeHistorySheet extends StatelessWidget {
  const _TimeHistorySheet({required this.entries, required this.onClear});

  final List<TimeHistoryEntry> entries;
  final VoidCallback onClear;

  @override
  Widget build(BuildContext context) {
    final secondary = CalcColors.secondaryText(context);
    final onSurface = Theme.of(context).colorScheme.onSurface;
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 12),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Text(
                  '时间计算历史',
                  style: TextStyle(
                    fontSize: 17,
                    fontWeight: FontWeight.w600,
                    color: onSurface,
                  ),
                ),
                const Spacer(),
                TextButton(
                  key: const Key('time-history-clear'),
                  onPressed: entries.isEmpty ? null : onClear,
                  child: const Text('清空'),
                ),
              ],
            ),
            if (entries.isEmpty)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 24),
                child: Text(
                  '暂无历史',
                  key: const Key('time-history-empty'),
                  textAlign: TextAlign.center,
                  style: TextStyle(fontSize: 14, color: secondary),
                ),
              )
            else
              ConstrainedBox(
                constraints: const BoxConstraints(maxHeight: 420),
                child: ListView.separated(
                  shrinkWrap: true,
                  itemCount: entries.length,
                  separatorBuilder: (context, index) =>
                      Divider(height: 1, color: CalcColors.divider(context)),
                  itemBuilder: (context, index) {
                    final entry = entries[index];
                    return ListTile(
                      key: Key('time-history-entry-$index'),
                      contentPadding: EdgeInsets.zero,
                      title: Text(
                        entry.expression,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 15,
                          fontFeatures: CalcText.tabular,
                          color: secondary,
                        ),
                      ),
                      subtitle: Text(
                        entry.resultText,
                        style: TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.w600,
                          fontFeatures: CalcText.tabular,
                          color: onSurface,
                        ),
                      ),
                    );
                  },
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class TimeDifferenceView extends StatelessWidget {
  const TimeDifferenceView({super.key});

  @override
  Widget build(BuildContext context) => const _TimeDifferenceView();
}

class _TimeDifferenceView extends StatefulWidget {
  const _TimeDifferenceView();

  @override
  State<_TimeDifferenceView> createState() => _TimeDifferenceViewState();
}

class _TimeDifferenceViewState extends State<_TimeDifferenceView> {
  TimeOfDay _start = const TimeOfDay(hour: 9, minute: 0);
  TimeOfDay _end = const TimeOfDay(hour: 18, minute: 0);

  Future<void> _pick({required bool isStart}) async {
    final picked = await showTimePicker(
      context: context,
      initialTime: isStart ? _start : _end,
      helpText: isStart ? '选择开始时间' : '选择结束时间',
    );
    if (picked == null || !mounted) return;
    setState(() {
      if (isStart) {
        _start = picked;
      } else {
        _end = picked;
      }
    });
  }

  String _formatTime(TimeOfDay value) {
    return '${twoDigits(value.hour)}:${twoDigits(value.minute)}';
  }

  @override
  Widget build(BuildContext context) {
    final startMinutes = _start.hour * 60 + _start.minute;
    final endMinutes = _end.hour * 60 + _end.minute;
    var diffMinutes = endMinutes - startMinutes;
    final crossDay = diffMinutes < 0;
    if (crossDay) {
      diffMinutes += 24 * 60;
    }
    final totalSeconds = diffMinutes * 60;

    return ListView(
      padding: const EdgeInsets.fromLTRB(22, 8, 22, 24),
      children: [
        _TimeField(
          key: const Key('time-diff-start'),
          label: '开始时间',
          value: _formatTime(_start),
          onTap: () => _pick(isStart: true),
        ),
        const SizedBox(height: 10),
        _TimeField(
          key: const Key('time-diff-end'),
          label: '结束时间',
          value: _formatTime(_end),
          onTap: () => _pick(isStart: false),
        ),
        if (crossDay)
          Padding(
            padding: const EdgeInsets.only(top: 10),
            child: Text(
              '结束时间早于开始时间，已按次日计算。',
              style: TextStyle(
                fontSize: 13,
                color: CalcColors.secondaryText(context),
              ),
            ),
          ),
        const SizedBox(height: 10),
        TimeResultCard(
          title: '计算结果',
          rows: [
            TimeResultRow(
              label: '时长',
              value: formatDuration(totalSeconds),
              emphasized: true,
              valueKey: const Key('time-diff-result'),
            ),
            TimeResultRow(
              label: '总分钟',
              value: '${formatCount(diffMinutes)} 分钟',
            ),
            TimeResultRow(label: '跨天', value: crossDay ? '是' : '否'),
          ],
        ),
        const TimeNote(text: '两时刻差按 24 小时制；结束早于开始时自动按次日计算。'),
      ],
    );
  }
}

class _TimeField extends StatelessWidget {
  const _TimeField({
    super.key,
    required this.label,
    required this.value,
    required this.onTap,
  });

  final String label;
  final String value;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final secondary = CalcColors.secondaryText(context);
    return Material(
      color: CalcColors.keyBackground(context),
      borderRadius: BorderRadius.circular(CalcRadius.card),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            children: [
              Text(label, style: TextStyle(fontSize: 15, color: secondary)),
              const Spacer(),
              Text(
                value,
                style: TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.w500,
                  fontFeatures: CalcText.tabular,
                  color: Theme.of(context).colorScheme.onSurface,
                ),
              ),
              const SizedBox(width: 8),
              Icon(Icons.access_time, size: 18, color: secondary),
            ],
          ),
        ),
      ),
    );
  }
}
