import 'package:flutter/material.dart';

import '../models/weather.dart';
import '../services/weather_service.dart';
import '../utils/constants.dart';

/// Cartão com a meteorologia atual (API externa Open-Meteo).
///
/// É um StatefulWidget porque guarda o pedido em curso (_weatherFuture)
/// e precisa de o repetir quando o utilizador carrega em "tentar novamente".
/// Este estado é local: só interessa a este widget, por isso usamos setState.
class WeatherCard extends StatefulWidget {
  final City city;

  const WeatherCard({super.key, required this.city});

  @override
  State<WeatherCard> createState() => _WeatherCardState();
}

class _WeatherCardState extends State<WeatherCard> {
  final WeatherService _weatherService = WeatherService();
  late Future<Weather> _weatherFuture;

  @override
  void initState() {
    super.initState();
    // Primeiro pedido: não é preciso setState porque o build ainda não correu.
    _weatherFuture = _weatherService.fetchCurrentWeather(widget.city);
  }

  /// Chamado quando o widget pai o redesenha com outros dados.
  /// Se a cidade mudou nas definições, pedimos a meteorologia de novo.
  @override
  void didUpdateWidget(covariant WeatherCard oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.city.name != widget.city.name) {
      _loadWeather();
    }
  }

  void _loadWeather() {
    setState(() {
      _weatherFuture = _weatherService.fetchCurrentWeather(widget.city);
    });
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Card(
      color: theme.colorScheme.primaryContainer,
      child: Padding(
        padding: const EdgeInsets.all(16),
        // FutureBuilder redesenha o cartão quando o pedido termina.
        child: FutureBuilder<Weather>(
          future: _weatherFuture,
          builder: (context, snapshot) {
            // 1) A carregar
            if (snapshot.connectionState == ConnectionState.waiting) {
              return const SizedBox(
                height: 56,
                child: Center(child: CircularProgressIndicator()),
              );
            }

            // 2) Erro (sem internet, API em baixo, resposta inválida...)
            if (snapshot.hasError) {
              return Row(
                children: [
                  const Icon(Icons.cloud_off),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      'Meteorologia indisponível: ${snapshot.error}',
                      style: theme.textTheme.bodyMedium,
                    ),
                  ),
                  IconButton(
                    tooltip: 'Tentar novamente',
                    onPressed: _loadWeather,
                    icon: const Icon(Icons.refresh),
                  ),
                ],
              );
            }

            // 3) Sucesso
            final weather = snapshot.data!;
            return Row(
              children: [
                Icon(weather.icon, size: 40,
                    color: theme.colorScheme.onPrimaryContainer),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        '${widget.city.name} · '
                        '${weather.temperature.toStringAsFixed(0)}°C',
                        style: theme.textTheme.titleMedium,
                      ),
                      Text(
                        '${weather.description} · vento '
                        '${weather.windSpeed.toStringAsFixed(0)} km/h',
                        style: theme.textTheme.bodySmall,
                      ),
                      const SizedBox(height: 2),
                      Text(
                        weather.isGoodForOutdoorTasks
                            ? 'Bom dia para tarefas ao ar livre!'
                            : 'Melhor planear tarefas dentro de casa.',
                        style: theme.textTheme.bodySmall
                            ?.copyWith(fontWeight: FontWeight.w600),
                      ),
                    ],
                  ),
                ),
                IconButton(
                  tooltip: 'Atualizar',
                  onPressed: _loadWeather,
                  icon: const Icon(Icons.refresh),
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}
