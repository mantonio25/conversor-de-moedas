import 'package:flutter/material.dart';

/// Widget de Calculadora Rápida para facilitar operações financeiras
/// e permitir a transferência do resultado direto para a conversão de moedas.
class QuickCalculator extends StatefulWidget {
  final ValueChanged<double>? onApplyToConverter;

  const QuickCalculator({
    super.key,
    this.onApplyToConverter,
  });

  @override
  State<QuickCalculator> createState() => _QuickCalculatorState();
}

class _QuickCalculatorState extends State<QuickCalculator> {
  String _display = '0';
  String _history = '';
  double? _firstOperand;
  String? _operator;
  bool _shouldResetDisplay = false;
  bool _isExpanded = true;

  /// Adiciona um dígito ao display.
  void _inputDigit(String digit) {
    setState(() {
      if (_display == '0' || _shouldResetDisplay) {
        _display = digit;
        _shouldResetDisplay = false;
      } else {
        if (_display.length < 12) {
          _display += digit;
        }
      }
    });
  }

  /// Adiciona separador decimal (vírgula).
  void _inputDecimal() {
    setState(() {
      if (_shouldResetDisplay) {
        _display = '0,';
        _shouldResetDisplay = false;
      } else if (!_display.contains(',')) {
        _display += ',';
      }
    });
  }

  /// Define a operação matemática (+, -, ×, ÷).
  void _inputOperator(String op) {
    final currentVal = double.tryParse(_display.replaceAll(',', '.')) ?? 0.0;

    setState(() {
      if (_firstOperand != null && _operator != null && !_shouldResetDisplay) {
        _executeCalculation();
      } else {
        _firstOperand = currentVal;
      }

      _operator = op;
      _history = '${_formatNumber(_firstOperand!)} $op';
      _shouldResetDisplay = true;
    });
  }

  /// Executa o cálculo entre operandos.
  void _executeCalculation() {
    if (_firstOperand == null || _operator == null) return;

    final secondOperand =
        double.tryParse(_display.replaceAll(',', '.')) ?? 0.0;
    double result = 0.0;

    switch (_operator) {
      case '+':
        result = _firstOperand! + secondOperand;
        break;
      case '-':
        result = _firstOperand! - secondOperand;
        break;
      case '×':
        result = _firstOperand! * secondOperand;
        break;
      case '÷':
        if (secondOperand != 0) {
          result = _firstOperand! / secondOperand;
        } else {
          _display = 'Erro';
          _history = '';
          _firstOperand = null;
          _operator = null;
          _shouldResetDisplay = true;
          return;
        }
        break;
    }

    _history =
        '${_formatNumber(_firstOperand!)} $_operator ${_formatNumber(secondOperand)} =';
    _display = _formatNumber(result);
    _firstOperand = result;
    _operator = null;
    _shouldResetDisplay = true;
  }

  /// Calcula a porcentagem do valor atual.
  void _percentage() {
    final currentVal = double.tryParse(_display.replaceAll(',', '.')) ?? 0.0;
    final result = currentVal / 100.0;
    setState(() {
      _display = _formatNumber(result);
      _shouldResetDisplay = true;
    });
  }

  /// Apaga o último caractere digitado.
  void _backspace() {
    setState(() {
      if (_display.length > 1 && _display != 'Erro') {
        _display = _display.substring(0, _display.length - 1);
      } else {
        _display = '0';
      }
    });
  }

  /// Limpa todos os estados da calculadora.
  void _clear() {
    setState(() {
      _display = '0';
      _history = '';
      _firstOperand = null;
      _operator = null;
      _shouldResetDisplay = false;
    });
  }

  /// Formata números sem zeros desnecessários no final.
  String _formatNumber(double number) {
    if (number.isInfinite || number.isNaN) return 'Erro';
    if (number % 1 == 0) {
      return number.toInt().toString();
    }
    return number.toStringAsFixed(4).replaceAll('.', ',').replaceFirst(
          RegExp(r',?0+$'),
          '',
        );
  }

  /// Envia o valor atual da calculadora para o campo de conversão.
  void _applyToConverter() {
    final val = double.tryParse(_display.replaceAll(',', '.')) ?? 0.0;
    if (widget.onApplyToConverter != null) {
      widget.onApplyToConverter!(val);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Valor $_display aplicado na Conversão Instantânea!',
            style: const TextStyle(fontWeight: FontWeight.bold),
          ),
          backgroundColor: const Color(0xFF10B981),
          duration: const Duration(seconds: 2),
          behavior: SnackBarBehavior.floating,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Container(
      margin: const EdgeInsets.only(top: 16.0),
      decoration: BoxDecoration(
        color: const Color(0xFF1E293B),
        borderRadius: BorderRadius.circular(16.0),
        border: Border.all(color: const Color(0xFF334155)),
      ),
      child: Column(
        children: [
          // Cabeçalho da Calculadora com botão de expandir/recolher
          InkWell(
            borderRadius: BorderRadius.circular(16.0),
            onTap: () {
              setState(() {
                _isExpanded = !_isExpanded;
              });
            },
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Row(
                    children: [
                      const Icon(
                        Icons.calculate_outlined,
                        color: Color(0xFF10B981),
                        size: 20,
                      ),
                      const SizedBox(width: 8),
                      Text(
                        'Calculadora Rápida',
                        style: theme.textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.bold,
                          color: Colors.white,
                        ),
                      ),
                    ],
                  ),
                  Icon(
                    _isExpanded
                        ? Icons.keyboard_arrow_up
                        : Icons.keyboard_arrow_down,
                    color: const Color(0xFF94A3B8),
                  ),
                ],
              ),
            ),
          ),

          if (_isExpanded) ...[
            const Divider(color: Color(0xFF334155), height: 1),
            Padding(
              padding: const EdgeInsets.all(16.0),
              child: Column(
                children: [
                  // Visor da Calculadora
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(14.0),
                    decoration: BoxDecoration(
                      color: const Color(0xFF0F172A),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: const Color(0xFF334155)),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        if (_history.isNotEmpty)
                          Text(
                            _history,
                            style: const TextStyle(
                              color: Color(0xFF64748B),
                              fontSize: 13,
                            ),
                          ),
                        const SizedBox(height: 4),
                        FittedBox(
                          fit: BoxFit.scaleDown,
                          alignment: Alignment.centerRight,
                          child: Text(
                            _display,
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 28,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 12),

                  // Teclado da Calculadora
                  _buildButtonRow([
                    _buildButton('C', color: const Color(0xFF7F1D1D), textColor: const Color(0xFFFCA5A5), onTap: _clear),
                    _buildButton('⌫', textColor: const Color(0xFF94A3B8), onTap: _backspace),
                    _buildButton('%', textColor: const Color(0xFF10B981), onTap: _percentage),
                    _buildButton('÷', textColor: const Color(0xFF10B981), isOperator: true, onTap: () => _inputOperator('÷')),
                  ]),
                  const SizedBox(height: 8),
                  _buildButtonRow([
                    _buildButton('7', onTap: () => _inputDigit('7')),
                    _buildButton('8', onTap: () => _inputDigit('8')),
                    _buildButton('9', onTap: () => _inputDigit('9')),
                    _buildButton('×', textColor: const Color(0xFF10B981), isOperator: true, onTap: () => _inputOperator('×')),
                  ]),
                  const SizedBox(height: 8),
                  _buildButtonRow([
                    _buildButton('4', onTap: () => _inputDigit('4')),
                    _buildButton('5', onTap: () => _inputDigit('5')),
                    _buildButton('6', onTap: () => _inputDigit('6')),
                    _buildButton('-', textColor: const Color(0xFF10B981), isOperator: true, onTap: () => _inputOperator('-')),
                  ]),
                  const SizedBox(height: 8),
                  _buildButtonRow([
                    _buildButton('1', onTap: () => _inputDigit('1')),
                    _buildButton('2', onTap: () => _inputDigit('2')),
                    _buildButton('3', onTap: () => _inputDigit('3')),
                    _buildButton('+', textColor: const Color(0xFF10B981), isOperator: true, onTap: () => _inputOperator('+')),
                  ]),
                  const SizedBox(height: 8),
                  _buildButtonRow([
                    _buildButton('0', flex: 2, onTap: () => _inputDigit('0')),
                    _buildButton(',', onTap: _inputDecimal),
                    _buildButton('=', color: const Color(0xFF10B981), textColor: Colors.white, isOperator: true, onTap: () {
                      setState(() {
                        _executeCalculation();
                      });
                    }),
                  ]),
                  const SizedBox(height: 12),

                  // Botão para usar o resultado da calculadora na conversão
                  SizedBox(
                    width: double.infinity,
                    child: OutlinedButton.icon(
                      onPressed: _applyToConverter,
                      icon: const Icon(Icons.arrow_upward, size: 18),
                      label: const Text('Aplicar valor na conversão'),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: const Color(0xFF10B981),
                        side: const BorderSide(color: Color(0xFF10B981)),
                        padding: const EdgeInsets.symmetric(vertical: 12),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(10),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }

  /// Constrói uma linha horizontal de botões.
  Widget _buildButtonRow(List<Widget> buttons) {
    return Row(
      children: buttons
          .map((b) => Expanded(
                flex: (b is _FlexibleButton) ? b.flex : 1,
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 4.0),
                  child: b,
                ),
              ))
          .toList(),
    );
  }

  /// Constrói um botão individual para a calculadora.
  Widget _buildButton(
    String label, {
    Color? color,
    Color? textColor,
    bool isOperator = false,
    int flex = 1,
    required VoidCallback onTap,
  }) {
    return _FlexibleButton(
      flex: flex,
      child: Material(
        color: color ?? const Color(0xFF0F172A),
        borderRadius: BorderRadius.circular(10),
        child: InkWell(
          borderRadius: BorderRadius.circular(10),
          onTap: onTap,
          child: Container(
            height: 44,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(10),
              border: Border.all(
                color: isOperator
                    ? const Color(0xFF10B981).withValues(alpha: 0.3)
                    : const Color(0xFF334155),
              ),
            ),
            child: Text(
              label,
              style: TextStyle(
                color: textColor ?? Colors.white,
                fontSize: 18,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Widget interno para suportar flex customizado em botões como o '0'.
class _FlexibleButton extends StatelessWidget {
  final int flex;
  final Widget child;

  const _FlexibleButton({
    required this.flex,
    required this.child,
  });

  @override
  Widget build(BuildContext context) {
    return child;
  }
}
