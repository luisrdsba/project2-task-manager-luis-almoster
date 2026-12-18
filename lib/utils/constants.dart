// Constantes usadas em toda a app.
// Ter estes valores num só sítio evita "hardcoded values" espalhados pelo código.

/// Nome da coleção no Firestore onde as tarefas são guardadas.
const String kTasksCollection = 'tasks';

/// Categorias disponíveis para organizar as tarefas.
const List<String> kCategories = [
  'Escola',
  'Pessoal',
  'Trabalho',
  'Saúde',
  'Outros',
];

/// Tempo máximo à espera do servidor numa escrita no Firestore.
/// Se passar este tempo (ex.: sem internet), a escrita fica guardada
/// localmente e o Firestore sincroniza-a sozinho quando houver ligação.
const Duration kFirestoreTimeout = Duration(seconds: 8);

/// Tempo máximo à espera da API de meteorologia.
const Duration kHttpTimeout = Duration(seconds: 10);

/// Cidade com coordenadas, usada para pedir a meteorologia.
class City {
  final String name;
  final double latitude;
  final double longitude;

  const City(this.name, this.latitude, this.longitude);
}

/// Cidades que o utilizador pode escolher no ecrã de definições.
const List<City> kCities = [
  City('Lisboa', 38.72, -9.14),
  City('Porto', 41.15, -8.61),
  City('Coimbra', 40.21, -8.43),
  City('Braga', 41.55, -8.42),
  City('Faro', 37.02, -7.93),
  City('Funchal', 32.65, -16.91),
];
