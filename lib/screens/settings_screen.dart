import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../providers/settings_provider.dart';
import '../utils/constants.dart';

/// PAINEL "Definições" (mostrado dentro do HomeScreen).
///
/// Preferências globais guardadas no SettingsProvider:
/// - tema escuro (muda a app toda);
/// - cidade da meteorologia (muda o cartão no painel das tarefas).
class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    // Consumer (Lab 3): o painel é redesenhado quando as definições mudam.
    return Consumer<SettingsProvider>(
      builder: (context, settings, child) {
        return Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 700),
            child: ListView(
              padding: const EdgeInsets.all(16),
              children: [
                // ---------------- Preferências ----------------
                Text('Preferências', style: theme.textTheme.titleMedium),
                const SizedBox(height: 8),
                Card(
                  child: Column(
                    children: [
                      SwitchListTile(
                        secondary: const Icon(Icons.dark_mode),
                        title: const Text('Tema escuro'),
                        value: settings.isDarkMode,
                        // context.read: só executa uma ação, não precisa de ouvir.
                        onChanged: (value) =>
                            context.read<SettingsProvider>().setDarkMode(value),
                      ),
                      ListTile(
                        leading: const Icon(Icons.location_city),
                        title: const Text('Cidade da meteorologia'),
                        trailing: DropdownButton<String>(
                          value: settings.city.name,
                          underline: const SizedBox.shrink(),
                          items: kCities
                              .map((c) => DropdownMenuItem(
                                    value: c.name,
                                    child: Text(c.name),
                                  ))
                              .toList(),
                          onChanged: (name) {
                            if (name == null) return;
                            context.read<SettingsProvider>().setCity(
                                  kCities.firstWhere((c) => c.name == name),
                                );
                          },
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 24),

                // ---------------- Sobre ----------------
                Text('Sobre', style: theme.textTheme.titleMedium),
                const SizedBox(height: 8),
                const Card(
                  child: Column(
                    children: [
                      ListTile(
                        leading: Icon(Icons.info_outline),
                        title: Text('Gestor de Tarefas'),
                        subtitle: Text('Versão 1.0.0 · Projeto de Flutter'),
                      ),
                      ListTile(
                        leading: Icon(Icons.cloud_outlined),
                        title: Text('Dados'),
                        subtitle: Text(
                            'Guardados no Firebase Cloud Firestore, '
                            'sincronizados em tempo real.'),
                      ),
                      ListTile(
                        leading: Icon(Icons.wb_sunny_outlined),
                        title: Text('Meteorologia'),
                        subtitle: Text('Fornecida pela API Open-Meteo.'),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}
