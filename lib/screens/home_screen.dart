import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';
import '../models/currency_model.dart';
import '../services/auth_service.dart';
import '../services/currency_service.dart';
import '../services/firestore_service.dart';
import '../widgets/currency_card.dart';
import '../widgets/quick_calculator.dart';

/// Formatador de entrada monetária que adiciona pontos de milhar e vírgula decimal automaticamente.
class CurrencyInputFormatter extends TextInputFormatter {
  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue oldValue,
    TextEditingValue newValue,
  ) {
    if (newValue.text.isEmpty) {
      return newValue.copyWith(text: '');
    }

    // Mantém apenas os dígitos numéricos
    final digitsOnly = newValue.text.replaceAll(RegExp(r'\D'), '');
    if (digitsOnly.isEmpty) {
      return const TextEditingValue(
        text: '',
        selection: TextSelection.collapsed(offset: 0),
      );
    }

    // Interpreta os dígitos considerando as últimas 2 casas como centavos
    final double value = double.parse(digitsOnly) / 100.0;
    final formatter = NumberFormat.currency(
      locale: 'pt_BR',
      symbol: '',
      decimalDigits: 2,
    );
    final String formatted = formatter.format(value).trim();

    return TextEditingValue(
      text: formatted,
      selection: TextSelection.collapsed(offset: formatted.length),
    );
  }
}

/// Informações auxiliares para exibição de cada moeda no seletor.
class CurrencyInfo {
  final String code;
  final String name;
  final String symbol;

  const CurrencyInfo({
    required this.code,
    required this.name,
    required this.symbol,
  });
}

/// Tela principal do Conversor de Moedas com suporte a Firebase Authentication,
/// Cloud Firestore para histórico, responsividade Desktop/Mobile e modo Dark Mode.
class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final CurrencyService _currencyService = CurrencyService();
  final AuthService _authService = AuthService();
  final FirestoreService _firestoreService = FirestoreService();

  final TextEditingController _amountController =
      TextEditingController(text: '100,00');
  final ScrollController _scrollController = ScrollController();

  // Controle de Abas (0 = Conversor, 1 = Histórico no Firestore)
  int _currentTabIndex = 0;

  // Moedas disponíveis para conversão
  static const List<CurrencyInfo> _availableCurrencies = [
    CurrencyInfo(code: 'BRL', name: 'Real Brasileiro', symbol: 'R\$'),
    CurrencyInfo(code: 'USD', name: 'Dólar Americano', symbol: 'US\$'),
    CurrencyInfo(code: 'EUR', name: 'Euro', symbol: '€'),
    CurrencyInfo(code: 'GBP', name: 'Libra Esterlina', symbol: '£'),
    CurrencyInfo(code: 'CAD', name: 'Dólar Canadense', symbol: 'C\$'),
    CurrencyInfo(code: 'CHF', name: 'Franco Suíço', symbol: 'CHF'),
    CurrencyInfo(code: 'JPY', name: 'Iene Japonês', symbol: '¥'),
    CurrencyInfo(code: 'ARS', name: 'Peso Argentino', symbol: '\$'),
    CurrencyInfo(code: 'BTC', name: 'Bitcoin', symbol: '₿'),
    CurrencyInfo(code: 'ETH', name: 'Ethereum', symbol: 'Ξ'),
    CurrencyInfo(code: 'SOL', name: 'Solana', symbol: '◎'),
  ];

  // Estado da aplicação
  bool _isLoading = true;
  bool _isSavingConversion = false;
  String? _errorMessage;
  Map<String, CurrencyModel>? _currencies;

  // Seletores de conversão (Padrão: BRL -> USD)
  String _fromCurrencyCode = 'BRL';
  String _toCurrencyCode = 'USD';
  double _inputAmount = 100.0;

  @override
  void initState() {
    super.initState();
    _loadCurrencies();
  }

  @override
  void dispose() {
    _amountController.dispose();
    _scrollController.dispose();
    _currencyService.dispose();
    super.dispose();
  }

  /// Carrega as cotações em tempo real da AwesomeAPI.
  Future<void> _loadCurrencies() async {
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      final data = await _currencyService.fetchCurrencies();
      if (!mounted) return;
      setState(() {
        _currencies = data;
        _isLoading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _errorMessage = e.toString().replaceFirst('Exception: ', '');
        _isLoading = false;
      });
    }
  }

  /// Trata a alteração do valor digitado pelo usuário com máscara monetária automática.
  void _onAmountChanged(String value) {
    if (value.isEmpty) {
      setState(() {
        _inputAmount = 0.0;
      });
      return;
    }
    final clean = value.replaceAll('.', '').replaceAll(',', '.');
    final parsed = double.tryParse(clean) ?? 0.0;
    setState(() {
      _inputAmount = parsed;
    });
  }

  /// Limpa o campo de entrada de valor.
  void _clearAmount() {
    _amountController.clear();
    setState(() {
      _inputAmount = 0.0;
    });
  }

  /// Inverte a moeda de origem com a moeda de destino.
  void _swapCurrencies() {
    setState(() {
      final temp = _fromCurrencyCode;
      _fromCurrencyCode = _toCurrencyCode;
      _toCurrencyCode = temp;
    });
  }

  /// Ao tocar em um card de cotação, define a moeda como origem e rola suavemente ao topo.
  void _onCurrencyCardTapped(String currencyCode) {
    setState(() {
      _fromCurrencyCode = currencyCode;
    });

    if (_scrollController.hasClients) {
      _scrollController.animateTo(
        0.0,
        duration: const Duration(milliseconds: 400),
        curve: Curves.easeInOut,
      );
    }
  }

  /// Aplica o valor resultante da calculadora rápida no campo de conversão com máscara monetária.
  void _onApplyCalculatorValue(double value) {
    final formatter = NumberFormat.currency(
      locale: 'pt_BR',
      symbol: '',
      decimalDigits: 2,
    );
    final formatted = formatter.format(value).trim();
    setState(() {
      _inputAmount = value;
      _amountController.text = formatted;
    });
  }

  /// Salva a conversão atual no Cloud Firestore na conta do usuário logado.
  Future<void> _saveCurrentConversion() async {
    setState(() {
      _isSavingConversion = true;
    });

    final fromModel = _getCurrencyModel(_fromCurrencyCode);
    final toModel = _getCurrencyModel(_toCurrencyCode);

    final convertedAmount = CurrencyModel.convert(
      amount: _inputAmount,
      from: fromModel,
      to: toModel,
    );

    final rate = CurrencyModel.convert(
      amount: 1.0,
      from: fromModel,
      to: toModel,
    );

    try {
      await _firestoreService.saveConversion(
        fromCurrency: _fromCurrencyCode,
        toCurrency: _toCurrencyCode,
        amount: _inputAmount,
        rate: rate,
        convertedAmount: convertedAmount,
      );

      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Row(
            children: [
              Icon(Icons.check_circle, color: Colors.white, size: 20),
              SizedBox(width: 8),
              Expanded(
                child: Text(
                  'Conversão salva no histórico da nuvem com sucesso!',
                  style: TextStyle(fontWeight: FontWeight.bold),
                ),
              ),
            ],
          ),
          backgroundColor: Color(0xFF10B981),
          duration: Duration(seconds: 2),
          behavior: SnackBarBehavior.floating,
        ),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            e.toString().replaceFirst('Exception: ', ''),
            style: const TextStyle(fontWeight: FontWeight.bold),
          ),
          backgroundColor: const Color(0xFFEF4444),
          duration: const Duration(seconds: 3),
          behavior: SnackBarBehavior.floating,
        ),
      );
    } finally {
      if (mounted) {
        setState(() {
          _isSavingConversion = false;
        });
      }
    }
  }

  /// Exibe diálogo de confirmação para desconectar da conta.
  void _confirmSignOut() {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: const Color(0xFF1E293B),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: const Row(
          children: [
            Icon(Icons.logout_rounded, color: Color(0xFFEF4444)),
            SizedBox(width: 10),
            Text('Sair da Conta', style: TextStyle(color: Colors.white)),
          ],
        ),
        content: Text(
          'Deseja realmente sair da conta (${_authService.currentUser?.email ?? 'usuário'})?',
          style: const TextStyle(color: Color(0xFF94A3B8)),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: const Text('Cancelar', style: TextStyle(color: Color(0xFF94A3B8))),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFFEF4444),
              foregroundColor: Colors.white,
            ),
            onPressed: () {
              Navigator.of(ctx).pop();
              _authService.signOut();
            },
            child: const Text('Sair'),
          ),
        ],
      ),
    );
  }

  /// Obtém a instância de [CurrencyModel] pelo código (com fallback para BRL).
  CurrencyModel _getCurrencyModel(String code) {
    if (code == 'BRL') return CurrencyModel.brl;
    return _currencies?[code] ??
        CurrencyModel(
          code: code,
          name: code,
          bid: 1.0,
          high: 1.0,
          low: 1.0,
          pctChange: 0.0,
          createDate: '',
        );
  }

  /// Retorna o símbolo monetário da moeda selecionada.
  String _getSymbol(String code) {
    return _availableCurrencies
        .firstWhere((c) => c.code == code,
            orElse: () => CurrencyInfo(code: code, name: code, symbol: code))
        .symbol;
  }

  /// Formata números utilizando o pacote intl com padrão pt_BR e separadores de milhar.
  String _formatNumberWithLocale(double value, int decimalDigits) {
    final formatter = NumberFormat.currency(
      locale: 'pt_BR',
      symbol: '',
      decimalDigits: decimalDigits,
    );
    return formatter.format(value).trim();
  }

  /// Formata o resultado convertido com a quantidade de casas decimais ideal e separador de milhar.
  String _formatConvertedValue(double value, String targetCode) {
    if (targetCode == 'BTC' || targetCode == 'ETH') {
      return _formatNumberWithLocale(value, 6);
    }
    if (targetCode == 'SOL') {
      return _formatNumberWithLocale(value, 4);
    }
    if (value > 0 && value < 0.01) {
      return _formatNumberWithLocale(value, 6);
    }
    if (value > 0 && value < 1.0) {
      return _formatNumberWithLocale(value, 4);
    }
    return _formatNumberWithLocale(value, 2);
  }

  /// Retorna a data e hora da última atualização dos dados.
  String _getLastUpdateDate() {
    if (_currencies == null || _currencies!.isEmpty) return '';
    return _currencies!.values.first.createDate;
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Scaffold(
      backgroundColor: const Color(0xFF0F172A), // Fundo azul-marinho profundo
      appBar: AppBar(
        title: Text(
          _currentTabIndex == 0 ? 'Conversor de Moedas' : 'Meu Histórico na Nuvem',
          style: const TextStyle(fontWeight: FontWeight.bold),
        ),
        centerTitle: true,
        backgroundColor: const Color(0xFF1E293B),
        elevation: 0,
        actions: [
          if (_currentTabIndex == 0)
            IconButton(
              icon: const Icon(Icons.refresh),
              tooltip: 'Atualizar Cotações',
              onPressed: _isLoading ? null : _loadCurrencies,
            ),
          IconButton(
            icon: const Icon(Icons.logout_rounded),
            tooltip: 'Sair da Conta',
            onPressed: _confirmSignOut,
          ),
        ],
      ),
      body: _currentTabIndex == 0 ? _buildConverterBody(theme) : _buildHistoryBody(theme),
      bottomNavigationBar: Container(
        decoration: const BoxDecoration(
          border: Border(
            top: BorderSide(color: Color(0xFF334155), width: 0.8),
          ),
        ),
        child: BottomNavigationBar(
          currentIndex: _currentTabIndex,
          onTap: (index) {
            setState(() {
              _currentTabIndex = index;
            });
          },
          backgroundColor: const Color(0xFF1E293B),
          selectedItemColor: const Color(0xFF10B981),
          unselectedItemColor: const Color(0xFF94A3B8),
          elevation: 8,
          items: const [
            BottomNavigationBarItem(
              icon: Icon(Icons.currency_exchange),
              label: 'Conversor',
            ),
            BottomNavigationBarItem(
              icon: Icon(Icons.history_rounded),
              label: 'Histórico',
            ),
          ],
        ),
      ),
    );
  }

  /// Constrói a aba do Conversor com Cotações e Calculadora.
  Widget _buildConverterBody(ThemeData theme) {
    if (_isLoading) {
      return const Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            CircularProgressIndicator(
              color: Color(0xFF10B981),
            ),
            SizedBox(height: 16),
            Text(
              'Atualizando cotações em tempo real...',
              style: TextStyle(color: Color(0xFF94A3B8)),
            ),
          ],
        ),
      );
    }

    if (_errorMessage != null) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24.0),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Icon(
                Icons.error_outline_rounded,
                size: 64,
                color: Color(0xFFF87171),
              ),
              const SizedBox(height: 16),
              Text(
                'Falha na Comunicação',
                style: theme.textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.bold,
                  color: Colors.white,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                _errorMessage!,
                textAlign: TextAlign.center,
                style: const TextStyle(color: Color(0xFF94A3B8)),
              ),
              const SizedBox(height: 24),
              ElevatedButton.icon(
                onPressed: _loadCurrencies,
                icon: const Icon(Icons.refresh),
                label: const Text('Tentar Novamente'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF10B981),
                  foregroundColor: Colors.white,
                  padding:
                      const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
              ),
            ],
          ),
        ),
      );
    }

    return RefreshIndicator(
      onRefresh: _loadCurrencies,
      color: const Color(0xFF10B981),
      backgroundColor: const Color(0xFF1E293B),
      child: SingleChildScrollView(
        controller: _scrollController,
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 12.0),
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 600),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // Área de Conversão Instantânea Flexível
                _buildInteractiveConverter(theme),

                // Calculadora Rápida Integrada
                QuickCalculator(
                  onApplyToConverter: _onApplyCalculatorValue,
                ),
                const SizedBox(height: 24),

                // Cabeçalho da Lista de Cotações
                Row(
                  children: [
                    const Icon(
                      Icons.show_chart,
                      color: Color(0xFF10B981),
                      size: 20,
                    ),
                    const SizedBox(width: 8),
                    Text(
                      'Cotações do Mercado Hoje (10 Moedas)',
                      style: theme.textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.bold,
                        color: Colors.white,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),

                // Lista de cards interativos com as 10 moedas
                ..._buildCurrencyList(),

                const SizedBox(height: 20),

                // Rodapé com data/hora da última atualização (createDate)
                Center(
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(
                        Icons.access_time,
                        size: 14,
                        color: Color(0xFF64748B),
                      ),
                      const SizedBox(width: 6),
                      Text(
                        'Última atualização: ${_getLastUpdateDate()}',
                        style: const TextStyle(
                          color: Color(0xFF64748B),
                          fontSize: 12,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),
              ],
            ),
          ),
        ),
      ),
    );
  }

  /// Constrói o componente de Conversão Instantânea com escolha de moeda de origem e destino,
  /// além do botão para salvar no Cloud Firestore.
  Widget _buildInteractiveConverter(ThemeData theme) {
    final fromModel = _getCurrencyModel(_fromCurrencyCode);
    final toModel = _getCurrencyModel(_toCurrencyCode);

    final convertedAmount = CurrencyModel.convert(
      amount: _inputAmount,
      from: fromModel,
      to: toModel,
    );

    final fromSymbol = _getSymbol(_fromCurrencyCode);
    final toSymbol = _getSymbol(_toCurrencyCode);
    final formattedResult =
        _formatConvertedValue(convertedAmount, _toCurrencyCode);

    // Cotação unitária (1 DE = X PARA)
    final unitRate = CurrencyModel.convert(
      amount: 1.0,
      from: fromModel,
      to: toModel,
    );
    final formattedUnitRate = _formatConvertedValue(unitRate, _toCurrencyCode);

    return Container(
      padding: const EdgeInsets.all(18.0),
      decoration: BoxDecoration(
        color: const Color(0xFF1E293B),
        borderRadius: BorderRadius.circular(16.0),
        border: Border.all(
          color: const Color(0xFF334155),
          width: 1.0,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(
                Icons.currency_exchange,
                color: Color(0xFF10B981),
                size: 20,
              ),
              const SizedBox(width: 8),
              Text(
                'Conversão Instantânea',
                style: theme.textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.bold,
                  color: Colors.white,
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),

          // Seletores de Moeda: De -> Inverter -> Para
          Row(
            children: [
              Expanded(
                child: _buildCurrencyDropdown(
                  label: 'De',
                  value: _fromCurrencyCode,
                  onChanged: (newVal) {
                    if (newVal != null) {
                      setState(() {
                        _fromCurrencyCode = newVal;
                      });
                    }
                  },
                ),
              ),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 8.0),
                child: IconButton.filledTonal(
                  onPressed: _swapCurrencies,
                  icon: const Icon(Icons.swap_horiz_rounded),
                  tooltip: 'Inverter Moedas',
                  style: IconButton.styleFrom(
                    backgroundColor: const Color(0xFF0F172A),
                    foregroundColor: const Color(0xFF10B981),
                  ),
                ),
              ),
              Expanded(
                child: _buildCurrencyDropdown(
                  label: 'Para',
                  value: _toCurrencyCode,
                  onChanged: (newVal) {
                    if (newVal != null) {
                      setState(() {
                        _toCurrencyCode = newVal;
                      });
                    }
                  },
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),

          // Campo de digitação de valor com máscara monetária automática
          TextField(
            controller: _amountController,
            keyboardType: TextInputType.number,
            inputFormatters: [
              FilteringTextInputFormatter.digitsOnly,
              CurrencyInputFormatter(),
            ],
            style: const TextStyle(
              color: Colors.white,
              fontSize: 18,
              fontWeight: FontWeight.bold,
            ),
            onChanged: _onAmountChanged,
            decoration: InputDecoration(
              labelText: 'Quantia a converter',
              labelStyle: const TextStyle(color: Color(0xFF94A3B8)),
              prefixText: '$fromSymbol ',
              prefixStyle: const TextStyle(
                color: Color(0xFF10B981),
                fontSize: 18,
                fontWeight: FontWeight.bold,
              ),
              suffixIcon: _amountController.text.isNotEmpty
                  ? IconButton(
                      icon: const Icon(Icons.clear, color: Color(0xFF94A3B8)),
                      onPressed: _clearAmount,
                    )
                  : null,
              filled: true,
              fillColor: const Color(0xFF0F172A),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: const BorderSide(color: Color(0xFF334155)),
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide:
                    const BorderSide(color: Color(0xFF10B981), width: 1.8),
              ),
            ),
          ),
          const SizedBox(height: 18),

          // Box com o Resultado Convertido em Destaque
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(16.0),
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                colors: [Color(0xFF0F172A), Color(0xFF132338)],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              borderRadius: BorderRadius.circular(14),
              border: Border.all(
                  color: const Color(0xFF10B981).withValues(alpha: 0.4)),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Valor Convertido',
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: const Color(0xFF94A3B8),
                  ),
                ),
                const SizedBox(height: 4),
                FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.centerLeft,
                  child: Text(
                    '$toSymbol $formattedResult $_toCurrencyCode',
                    style: const TextStyle(
                      color: Color(0xFF10B981),
                      fontSize: 26,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  'Taxa: 1 $_fromCurrencyCode = $formattedUnitRate $_toCurrencyCode',
                  style: const TextStyle(
                    color: Color(0xFF64748B),
                    fontSize: 12,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),

          // Botão: Salvar Conversão no Histórico (Cloud Firestore)
          SizedBox(
            width: double.infinity,
            child: ElevatedButton.icon(
              onPressed: _isSavingConversion ? null : _saveCurrentConversion,
              icon: _isSavingConversion
                  ? const SizedBox(
                      width: 16,
                      height: 16,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: Colors.white,
                      ),
                    )
                  : const Icon(Icons.bookmark_add_outlined, size: 20),
              label: Text(
                _isSavingConversion ? 'Salvando...' : 'Salvar Conversão no Histórico',
                style: const TextStyle(fontWeight: FontWeight.bold),
              ),
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF10B981),
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(vertical: 12),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
                elevation: 2,
              ),
            ),
          ),
        ],
      ),
    );
  }

  /// Constrói o Dropdown para seleção de moeda.
  Widget _buildCurrencyDropdown({
    required String label,
    required String value,
    required ValueChanged<String?> onChanged,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
      decoration: BoxDecoration(
        color: const Color(0xFF0F172A),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: const Color(0xFF334155)),
      ),
      child: DropdownButtonHideUnderline(
        child: DropdownButton<String>(
          value: value,
          isExpanded: true,
          dropdownColor: const Color(0xFF1E293B),
          style: const TextStyle(
            color: Colors.white,
            fontWeight: FontWeight.bold,
            fontSize: 14,
          ),
          icon: const Icon(Icons.keyboard_arrow_down, color: Color(0xFF94A3B8)),
          onChanged: onChanged,
          items: _availableCurrencies.map((c) {
            return DropdownMenuItem<String>(
              value: c.code,
              child: Row(
                children: [
                  Text(
                    c.code,
                    style: const TextStyle(
                      color: Color(0xFF10B981),
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      c.name,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 12,
                      ),
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ],
              ),
            );
          }).toList(),
        ),
      ),
    );
  }

  /// Constrói a lista ordenada de cards para as 10 moedas suportadas com callback de toque.
  List<Widget> _buildCurrencyList() {
    final currencies = _currencies ?? {};
    const order = [
      'USD',
      'EUR',
      'GBP',
      'CAD',
      'CHF',
      'JPY',
      'ARS',
      'BTC',
      'ETH',
      'SOL',
    ];

    final List<Widget> cards = [];
    for (final code in order) {
      final currency = currencies[code];
      if (currency != null) {
        cards.add(
          CurrencyCard(
            currency: currency,
            onTap: () => _onCurrencyCardTapped(currency.code),
          ),
        );
      }
    }
    return cards;
  }

  /// Constrói a aba do Histórico Salvo no Cloud Firestore com StreamBuilder em tempo real.
  Widget _buildHistoryBody(ThemeData theme) {
    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 600),
        child: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
          stream: _firestoreService.getConversionsStream(),
          builder: (context, snapshot) {
            if (snapshot.connectionState == ConnectionState.waiting) {
              return const Center(
                child: CircularProgressIndicator(
                  color: Color(0xFF10B981),
                ),
              );
            }

            if (snapshot.hasError) {
              return Center(
                child: Padding(
                  padding: const EdgeInsets.all(24.0),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      const Icon(
                        Icons.cloud_off_rounded,
                        size: 64,
                        color: Color(0xFFF87171),
                      ),
                      const SizedBox(height: 16),
                      const Text(
                        'Erro ao carregar histórico',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        snapshot.error.toString(),
                        textAlign: TextAlign.center,
                        style: const TextStyle(color: Color(0xFF94A3B8)),
                      ),
                    ],
                  ),
                ),
              );
            }

            final docs = snapshot.data?.docs ?? [];

            if (docs.isEmpty) {
              return Center(
                child: Padding(
                  padding: const EdgeInsets.all(32.0),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Container(
                        padding: const EdgeInsets.all(24),
                        decoration: BoxDecoration(
                          color: const Color(0xFF1E293B),
                          shape: BoxShape.circle,
                          border: Border.all(color: const Color(0xFF334155)),
                        ),
                        child: const Icon(
                          Icons.bookmark_border_rounded,
                          size: 56,
                          color: Color(0xFF94A3B8),
                        ),
                      ),
                      const SizedBox(height: 20),
                      const Text(
                        'Nenhum histórico salvo ainda',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 8),
                      const Text(
                        'Faça uma conversão na primeira aba e clique em "Salvar Conversão no Histórico" para sincronizá-la aqui na nuvem.',
                        textAlign: TextAlign.center,
                        style: TextStyle(color: Color(0xFF94A3B8), fontSize: 14),
                      ),
                      const SizedBox(height: 24),
                      ElevatedButton.icon(
                        onPressed: () {
                          setState(() {
                            _currentTabIndex = 0;
                          });
                        },
                        icon: const Icon(Icons.currency_exchange),
                        label: const Text('Fazer Conversão'),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: const Color(0xFF10B981),
                          foregroundColor: Colors.white,
                          padding: const EdgeInsets.symmetric(
                              horizontal: 20, vertical: 12),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(10),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              );
            }

            return ListView.builder(
              padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 16.0),
              itemCount: docs.length + 1,
              itemBuilder: (context, index) {
                // Cabeçalho da Lista
                if (index == 0) {
                  return Padding(
                    padding: const EdgeInsets.only(bottom: 12.0),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Row(
                          children: [
                            const Icon(
                              Icons.cloud_done_outlined,
                              color: Color(0xFF10B981),
                              size: 18,
                            ),
                            const SizedBox(width: 8),
                            Text(
                              'Histórico Salvo (${docs.length})',
                              style: const TextStyle(
                                color: Colors.white,
                                fontWeight: FontWeight.bold,
                                fontSize: 16,
                              ),
                            ),
                          ],
                        ),
                        Text(
                          _authService.currentUser?.email ?? '',
                          style: const TextStyle(
                            color: Color(0xFF64748B),
                            fontSize: 12,
                          ),
                        ),
                      ],
                    ),
                  );
                }

                final doc = docs[index - 1];
                final data = doc.data();

                final from = data['fromCurrency'] as String? ?? '';
                final to = data['toCurrency'] as String? ?? '';
                final amount = (data['amount'] as num?)?.toDouble() ?? 0.0;
                final rate = (data['rate'] as num?)?.toDouble() ?? 0.0;
                final convertedAmount =
                    (data['convertedAmount'] as num?)?.toDouble() ?? 0.0;
                final timestamp = data['createdAt'] as Timestamp?;

                String formattedDate = 'Recentemente';
                if (timestamp != null) {
                  final date = timestamp.toDate();
                  formattedDate = DateFormat('dd/MM/yyyy HH:mm').format(date);
                }

                final fromSymbol = _getSymbol(from);
                final toSymbol = _getSymbol(to);

                return Container(
                  margin: const EdgeInsets.only(bottom: 10.0),
                  padding: const EdgeInsets.all(16.0),
                  decoration: BoxDecoration(
                    color: const Color(0xFF1E293B),
                    borderRadius: BorderRadius.circular(14.0),
                    border: Border.all(color: const Color(0xFF334155)),
                  ),
                  child: Row(
                    children: [
                      // Ícone de Par de Moedas
                      Container(
                        padding: const EdgeInsets.all(10),
                        decoration: BoxDecoration(
                          color: const Color(0xFF0F172A),
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: const Icon(
                          Icons.swap_horiz_rounded,
                          color: Color(0xFF10B981),
                          size: 24,
                        ),
                      ),
                      const SizedBox(width: 14),

                      // Informações de Conversão
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Text(
                                  '$from → $to',
                                  style: const TextStyle(
                                    color: Colors.white,
                                    fontWeight: FontWeight.bold,
                                    fontSize: 15,
                                  ),
                                ),
                                Text(
                                  formattedDate,
                                  style: const TextStyle(
                                    color: Color(0xFF64748B),
                                    fontSize: 11,
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 6),
                            Text(
                              '$fromSymbol ${_formatConvertedValue(amount, from)} = $toSymbol ${_formatConvertedValue(convertedAmount, to)}',
                              style: const TextStyle(
                                color: Color(0xFF10B981),
                                fontWeight: FontWeight.bold,
                                fontSize: 16,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              'Taxa utilizada: 1 $from = ${_formatConvertedValue(rate, to)} $to',
                              style: const TextStyle(
                                color: Color(0xFF94A3B8),
                                fontSize: 11,
                              ),
                            ),
                          ],
                        ),
                      ),

                      // Botão de Excluir do Firestore
                      IconButton(
                        icon: const Icon(
                          Icons.delete_outline_rounded,
                          color: Color(0xFFF87171),
                          size: 20,
                        ),
                        tooltip: 'Excluir do Histórico',
                        onPressed: () async {
                          await _firestoreService.deleteConversion(doc.id);
                          if (context.mounted) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(
                                content: Text('Registro removido do histórico.'),
                                duration: Duration(seconds: 1),
                                behavior: SnackBarBehavior.floating,
                              ),
                            );
                          }
                        },
                      ),
                    ],
                  ),
                );
              },
            );
          },
        ),
      ),
    );
  }
}
