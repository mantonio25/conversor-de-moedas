import 'dart:async';
import 'dart:convert';
import 'package:http/http.dart' as http;
import '../models/currency_model.dart';

/// Serviço responsável por obter as cotações em tempo real da AwesomeAPI.
class CurrencyService {
  /// Endpoint com 10 moedas populares incluindo Fiduciárias e Cripto (Solana, Bitcoin, Ethereum)
  static const String _baseUrl =
      'https://economia.awesomeapi.com.br/last/USD-BRL,EUR-BRL,BTC-BRL,GBP-BRL,CAD-BRL,JPY-BRL,CHF-BRL,ARS-BRL,ETH-BRL,SOL-BRL';

  final http.Client _client;

  /// Permite injeção de dependência do [http.Client] para facilitar testes.
  CurrencyService({http.Client? client}) : _client = client ?? http.Client();

  /// Realiza a requisição GET à API e retorna um mapa com as moedas indexadas
  /// pelo seu código ('USD', 'EUR', 'GBP', 'CAD', 'JPY', 'CHF', 'ARS', 'BTC', 'ETH', 'SOL').
  Future<Map<String, CurrencyModel>> fetchCurrencies() async {
    try {
      final response = await _client
          .get(Uri.parse(_baseUrl))
          .timeout(const Duration(seconds: 10));

      if (response.statusCode == 200) {
        // Decodifica a resposta com suporte a caracteres acentuados (UTF-8)
        final Map<String, dynamic> data =
            jsonDecode(utf8.decode(response.bodyBytes)) as Map<String, dynamic>;

        final Map<String, CurrencyModel> result = {};

        data.forEach((key, value) {
          if (value is Map<String, dynamic>) {
            final currency = CurrencyModel.fromJson(value);
            if (currency.code.isNotEmpty) {
              result[currency.code] = currency;
            }
          }
        });

        if (result.isEmpty) {
          throw const FormatException('Nenhuma cotação foi encontrada na resposta da API.');
        }

        return result;
      } else {
        throw Exception('Falha no servidor da API (Código HTTP: ${response.statusCode})');
      }
    } on TimeoutException {
      throw TimeoutException('A requisição demorou muito para responder. Verifique sua conexão.');
    } on FormatException catch (e) {
      throw FormatException('Erro ao processar dados da moeda: ${e.message}');
    } on http.ClientException catch (e) {
      throw Exception('Erro de conexão ou rede: ${e.message}');
    } catch (e) {
      throw Exception('Não foi possível carregar as cotações: $e');
    }
  }

  /// Fecha o cliente HTTP caso necessário.
  void dispose() {
    _client.close();
  }
}
