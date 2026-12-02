import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../models/currency_model.dart';

/// Card interativo que exibe a cotação de uma moeda e permite selecioná-la ao tocar.
class CurrencyCard extends StatelessWidget {
  final CurrencyModel currency;
  final VoidCallback? onTap;

  const CurrencyCard({
    super.key,
    required this.currency,
    this.onTap,
  });

  /// Formata números monetários utilizando o padrão brasileiro (pt_BR) do pacote intl.
  /// Inclui separadores de milhar (ponto) e decimais (vírgula).
  /// Moedas com valores pequenos (ex: Peso Argentino ou Iene) usam 4 casas decimais.
  String _formatCurrency(double value) {
    final int digits = (value > 0 && value < 1.0) ? 4 : 2;
    final formatter = NumberFormat.currency(
      locale: 'pt_BR',
      symbol: 'R\$',
      decimalDigits: digits,
    );
    return formatter.format(value);
  }

  /// Retorna o ícone correspondente a cada moeda cadastrada.
  IconData _getCurrencyIcon(String code) {
    switch (code) {
      case 'USD':
      case 'CAD':
        return Icons.attach_money;
      case 'EUR':
        return Icons.euro;
      case 'GBP':
        return Icons.currency_pound;
      case 'JPY':
        return Icons.currency_yen;
      case 'CHF':
        return Icons.account_balance_outlined;
      case 'ARS':
        return Icons.monetization_on_outlined;
      case 'BTC':
        return Icons.currency_bitcoin;
      case 'ETH':
        return Icons.diamond_outlined;
      case 'SOL':
        return Icons.flash_on_rounded;
      case 'BRL':
        return Icons.payments_outlined;
      default:
        return Icons.monetization_on_outlined;
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isPositive = currency.pctChange >= 0;

    // Cores temáticas para variação percentual
    final badgeBgColor = isPositive
        ? const Color(0xFF064E3B) // Verde escuro elegante
        : const Color(0xFF7F1D1D); // Vermelho escuro elegante
    final badgeTextColor = isPositive
        ? const Color(0xFF34D399) // Verde esmeralda claro
        : const Color(0xFFFCA5A5); // Vermelho claro

    return Container(
      margin: const EdgeInsets.symmetric(vertical: 6.0),
      decoration: BoxDecoration(
        color: const Color(0xFF1E293B), // Grafite azulado
        borderRadius: BorderRadius.circular(16.0),
        border: Border.all(
          color: const Color(0xFF334155), // Borda sutil
          width: 1.0,
        ),
      ),
      child: Material(
        color: Colors.transparent,
        borderRadius: BorderRadius.circular(16.0),
        child: InkWell(
          borderRadius: BorderRadius.circular(16.0),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.all(16.0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Linha superior: Ícone, Sigla, Nome e Badge de Variação
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(10.0),
                      decoration: BoxDecoration(
                        color: const Color(0xFF0F172A),
                        borderRadius: BorderRadius.circular(12.0),
                      ),
                      child: Icon(
                        _getCurrencyIcon(currency.code),
                        color: const Color(0xFF10B981), // Verde esmeralda
                        size: 24,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Text(
                                currency.code,
                                style: theme.textTheme.titleMedium?.copyWith(
                                  fontWeight: FontWeight.bold,
                                  color: Colors.white,
                                ),
                              ),
                              const SizedBox(width: 6),
                              const Icon(
                                Icons.touch_app_outlined,
                                size: 14,
                                color: Color(0xFF64748B),
                              ),
                            ],
                          ),
                          Text(
                            currency.name,
                            style: theme.textTheme.bodySmall?.copyWith(
                              color: const Color(0xFF94A3B8), // Cinza suave
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ],
                      ),
                    ),
                    // Badge de Variação Percentual
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 10, vertical: 6),
                      decoration: BoxDecoration(
                        color: badgeBgColor,
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            isPositive
                                ? Icons.arrow_upward
                                : Icons.arrow_downward,
                            size: 14,
                            color: badgeTextColor,
                          ),
                          const SizedBox(width: 4),
                          Text(
                            '${currency.pctChange >= 0 ? '+' : ''}${currency.pctChange.toStringAsFixed(2)}%',
                            style: TextStyle(
                              color: badgeTextColor,
                              fontWeight: FontWeight.bold,
                              fontSize: 12,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                // Linha intermediária: Cotação Atual em Reais
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  crossAxisAlignment: CrossAxisAlignment.baseline,
                  textBaseline: TextBaseline.alphabetic,
                  children: [
                    Text(
                      'Cotação atual',
                      style: theme.textTheme.bodyMedium?.copyWith(
                        color: const Color(0xFF94A3B8),
                      ),
                    ),
                    Text(
                      _formatCurrency(currency.bid),
                      style: theme.textTheme.titleLarge?.copyWith(
                        fontWeight: FontWeight.bold,
                        color: Colors.white,
                      ),
                    ),
                  ],
                ),
                const Divider(
                  color: Color(0xFF334155),
                  height: 20,
                  thickness: 0.8,
                ),
                // Linha inferior: Mínima e Máxima do Dia
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Row(
                      children: [
                        const Icon(
                          Icons.south_west,
                          size: 14,
                          color: Color(0xFF94A3B8),
                        ),
                        const SizedBox(width: 4),
                        Text(
                          'Mín: ${_formatCurrency(currency.low)}',
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: const Color(0xFF94A3B8),
                          ),
                        ),
                      ],
                    ),
                    Row(
                      children: [
                        const Icon(
                          Icons.north_east,
                          size: 14,
                          color: Color(0xFF94A3B8),
                        ),
                        const SizedBox(width: 4),
                        Text(
                          'Máx: ${_formatCurrency(currency.high)}',
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: const Color(0xFF94A3B8),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
