/// Modelo de dados que representa a cotação de uma moeda retornada pela AwesomeAPI.
class CurrencyModel {
  final String code;
  final String name;
  final double bid;
  final double high;
  final double low;
  final double pctChange;
  final String createDate;

  const CurrencyModel({
    required this.code,
    required this.name,
    required this.bid,
    required this.high,
    required this.low,
    required this.pctChange,
    required this.createDate,
  });

  /// Instância que representa o Real Brasileiro como moeda base.
  static const CurrencyModel brl = CurrencyModel(
    code: 'BRL',
    name: 'Real Brasileiro',
    bid: 1.0,
    high: 1.0,
    low: 1.0,
    pctChange: 0.0,
    createDate: '',
  );

  /// Cria uma instância a partir do JSON retornado pela AwesomeAPI.
  /// A API retorna números como strings (ex: "5.8234"), por isso utilizamos
  /// [double.tryParse] para conversão segura com valor padrão de fallback.
  factory CurrencyModel.fromJson(Map<String, dynamic> json) {
    return CurrencyModel(
      code: json['code'] as String? ?? '',
      name: json['name'] as String? ?? '',
      bid: double.tryParse(json['bid']?.toString() ?? '0') ?? 0.0,
      high: double.tryParse(json['high']?.toString() ?? '0') ?? 0.0,
      low: double.tryParse(json['low']?.toString() ?? '0') ?? 0.0,
      pctChange: double.tryParse(json['pctChange']?.toString() ?? '0') ?? 0.0,
      createDate: json['create_date'] as String? ?? '',
    );
  }

  /// Converte um valor em Reais (BRL) para a moeda representada.
  double convertFromBrl(double brlAmount) {
    if (bid <= 0) return 0.0;
    return brlAmount / bid;
  }

  /// Converte um valor entre quaisquer duas moedas suportadas.
  /// Primeiro converte a moeda de origem para Reais (BRL), e depois para a moeda de destino.
  static double convert({
    required double amount,
    required CurrencyModel from,
    required CurrencyModel to,
  }) {
    if (to.bid <= 0) return 0.0;
    final double amountInBrl = amount * from.bid;
    return amountInBrl / to.bid;
  }
}
