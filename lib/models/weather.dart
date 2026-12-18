import 'package:flutter/material.dart';

/// Meteorologia atual devolvida pela API Open-Meteo.
class Weather {
  final double temperature; // em °C
  final double windSpeed; // em km/h
  final int weatherCode; // código WMO (0 = céu limpo, 61 = chuva, etc.)

  const Weather({
    required this.temperature,
    required this.windSpeed,
    required this.weatherCode,
  });

  /// Cria um Weather a partir do JSON da API.
  /// Exemplo da resposta:
  /// { "current_weather": { "temperature": 17.3, "windspeed": 9.4, "weathercode": 3 } }
  factory Weather.fromJson(Map<String, dynamic> json) {
    final current = json['current_weather'];
    if (current is! Map<String, dynamic>) {
      // A resposta não tem o formato esperado.
      throw const FormatException('Resposta da meteorologia inválida');
    }

    return Weather(
      // Os números do JSON podem vir como int ou double, por isso usamos num.
      temperature: (current['temperature'] as num).toDouble(),
      windSpeed: (current['windspeed'] as num).toDouble(),
      weatherCode: (current['weathercode'] as num).toInt(),
    );
  }

  /// Descrição em português do código meteorológico.
  String get description {
    if (weatherCode == 0) return 'Céu limpo';
    if (weatherCode <= 2) return 'Pouco nublado';
    if (weatherCode == 3) return 'Nublado';
    if (weatherCode <= 48) return 'Nevoeiro';
    if (weatherCode <= 57) return 'Chuvisco';
    if (weatherCode <= 67) return 'Chuva';
    if (weatherCode <= 77) return 'Neve';
    if (weatherCode <= 82) return 'Aguaceiros';
    return 'Trovoada';
  }

  /// Ícone que corresponde ao tempo.
  IconData get icon {
    if (weatherCode == 0) return Icons.wb_sunny;
    if (weatherCode <= 3) return Icons.cloud_queue;
    if (weatherCode <= 48) return Icons.foggy;
    if (weatherCode <= 67 || (weatherCode >= 80 && weatherCode <= 82)) {
      return Icons.umbrella;
    }
    if (weatherCode <= 77) return Icons.ac_unit;
    return Icons.thunderstorm;
  }

  /// Bom tempo para tarefas ao ar livre: sem chuva/neve/trovoada e sem muito vento.
  bool get isGoodForOutdoorTasks => weatherCode <= 3 && windSpeed < 40;
}
