import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:http/http.dart' as http;

import '../models/weather.dart';
import '../utils/constants.dart';

/// Erro com uma mensagem já pronta para mostrar ao utilizador.
class WeatherException implements Exception {
  final String message;
  const WeatherException(this.message);

  @override
  String toString() => message;
}

/// Vai buscar a meteorologia atual à API pública Open-Meteo.
///
/// Porquê esta API? É gratuita, não precisa de chave (API key) e devolve
/// JSON simples. Na app serve para ajudar a planear tarefas ao ar livre.
class WeatherService {
  static const String _baseUrl = 'https://api.open-meteo.com/v1/forecast';

  /// Faz um pedido GET à API e devolve a meteorologia atual da [city].
  /// Lança WeatherException com uma mensagem amigável se algo correr mal.
  Future<Weather> fetchCurrentWeather(City city) async {
    final uri = Uri.parse(
      '$_baseUrl?latitude=${city.latitude}'
      '&longitude=${city.longitude}&current_weather=true',
    );

    try {
      final response = await http.get(uri).timeout(kHttpTimeout);

      if (response.statusCode != 200) {
        throw WeatherException(
          'O serviço de meteorologia respondeu com erro (${response.statusCode}).',
        );
      }

      final json = jsonDecode(response.body) as Map<String, dynamic>;
      return Weather.fromJson(json);
    } on SocketException {
      // Sem ligação à internet / servidor inacessível.
      throw const WeatherException('Sem ligação à internet.');
    } on TimeoutException {
      throw const WeatherException('A meteorologia demorou demasiado a responder.');
    } on FormatException {
      // O JSON veio mal formado ou com campos diferentes do esperado.
      throw const WeatherException('Resposta da meteorologia inválida.');
    } on WeatherException {
      rethrow;
    } catch (_) {
      throw const WeatherException('Não foi possível obter a meteorologia.');
    }
  }
}
