import 'package:flutter/material.dart';

import '../widgets/dialogs.dart';
import 'add_edit_screen.dart';
import 'settings_screen.dart';
import 'statistics_screen.dart';
import 'task_list_screen.dart';

/// ECRÃ PRINCIPAL — navegação entre os painéis da app.
///
/// Há uma só página (um só Scaffold) e o conteúdo do meio muda consoante o
/// painel escolhido. Aparece sempre só um painel de cada vez:
///   0 = Tarefas, 1 = Estatísticas, 2 = Definições.
///
/// Pode-se mudar de painel de duas formas (as duas mexem no mesmo
/// TabController, por isso ficam sempre sincronizadas):
///   - TabBar em baixo (como no Lab 2, Task 4);
///   - menu lateral à esquerda, o Drawer (como nos slides da Aula 1).
///
/// É um StatefulWidget porque guarda o índice do painel atual
/// (_currentIndex), que muda o título da AppBar e o botão "+".
class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

/// Informação de cada painel: título, texto da tab, ícone e o widget a mostrar.
class _Panel {
  final String title;
  final String tabLabel;
  final IconData icon;
  final Widget body;

  const _Panel(this.title, this.tabLabel, this.icon, this.body);
}

class _HomeScreenState extends State<HomeScreen>
    with SingleTickerProviderStateMixin {
  // SingleTickerProviderStateMixin é necessário para as animações do TabController.

  static const List<_Panel> _panels = [
    _Panel('As Minhas Tarefas', 'Tarefas', Icons.checklist, TaskListScreen()),
    _Panel('Estatísticas', 'Estatísticas', Icons.bar_chart, StatisticsScreen()),
    _Panel('Definições', 'Definições', Icons.settings, SettingsScreen()),
  ];

  late final TabController _tabController;
  int _currentIndex = 0;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: _panels.length, vsync: this);
    // Sempre que o painel muda (por toque ou por deslizar), atualizamos
    // o índice com setState para redesenhar o título e o botão "+".
    _tabController.addListener(() {
      if (_tabController.index != _currentIndex) {
        setState(() => _currentIndex = _tabController.index);
      }
    });
  }

  @override
  void dispose() {
    // Libertar o controller quando o ecrã é destruído.
    _tabController.dispose();
    super.dispose();
  }

  /// Escolher um painel no menu lateral.
  void _selectPanel(int index) {
    Navigator.pop(context); // fecha o Drawer
    _tabController.animateTo(index);
  }

  /// Abre o formulário de nova tarefa e espera pelo resultado.
  /// O formulário devolve uma mensagem com Navigator.pop(context, mensagem)
  /// e mostramo-la aqui numa SnackBar (Lab 2, Task 3).
  Future<void> _openAddTask() async {
    final result = await Navigator.push<String>(
      context,
      MaterialPageRoute(builder: (context) => const AddEditScreen()),
    );
    if (result != null && mounted) showSnackMessage(context, result);
  }

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;

    return Scaffold(
      appBar: AppBar(
        title: Text(_panels[_currentIndex].title),
      ),

      // ---- Menu lateral (abre pelo ícone ☰ ou deslizando da esquerda) ----
      drawer: Drawer(
        child: ListView(
          padding: EdgeInsets.zero,
          children: [
            DrawerHeader(
              decoration: BoxDecoration(color: colorScheme.primary),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  Icon(Icons.task_alt, size: 48, color: colorScheme.onPrimary),
                  const SizedBox(height: 8),
                  Text(
                    'Gestor de Tarefas',
                    style: TextStyle(color: colorScheme.onPrimary, fontSize: 24),
                  ),
                ],
              ),
            ),
            // Uma opção por painel; a do painel atual fica destacada.
            for (int i = 0; i < _panels.length; i++)
              ListTile(
                leading: Icon(_panels[i].icon),
                title: Text(_panels[i].tabLabel),
                selected: i == _currentIndex,
                onTap: () => _selectPanel(i),
              ),
            const Divider(),
            ListTile(
              leading: const Icon(Icons.info_outline),
              title: const Text('Sobre'),
              onTap: () {
                Navigator.pop(context); // fecha o Drawer
                showAboutDialog(
                  context: context,
                  applicationName: 'Gestor de Tarefas',
                  applicationVersion: '1.0.0',
                  applicationIcon: const Icon(Icons.task_alt),
                  children: const [
                    Text('Projeto 1 de Sistemas Móveis Empresariais.\n'
                        'Dados guardados no Firebase Cloud Firestore e '
                        'meteorologia da API Open-Meteo.'),
                  ],
                );
              },
            ),
          ],
        ),
      ),

      // ---- Conteúdo: só o painel escolhido é mostrado ----
      body: TabBarView(
        controller: _tabController,
        children: _panels.map((panel) => panel.body).toList(),
      ),

      // ---- Tabs em baixo (Lab 2) ----
      bottomNavigationBar: SafeArea(
        child: Container(
          decoration: BoxDecoration(
            border: Border(top: BorderSide(color: colorScheme.outlineVariant)),
          ),
          child: TabBar(
            controller: _tabController,
            tabs: _panels
                .map((panel) => Tab(icon: Icon(panel.icon), text: panel.tabLabel))
                .toList(),
            indicatorWeight: 3,
          ),
        ),
      ),

      // O botão "+" só aparece no painel das tarefas.
      floatingActionButton: _currentIndex == 0
          ? FloatingActionButton.extended(
              onPressed: _openAddTask,
              icon: const Icon(Icons.add),
              label: const Text('Nova tarefa'),
            )
          : null,
    );
  }
}
