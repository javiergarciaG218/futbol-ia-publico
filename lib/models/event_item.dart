// Representa un evento detectado durante el análisis
class EventItem {
  // Momento del partido (minuto:segundo)
  final Duration time;

  // Título corto del evento
  final String title;

  // Descripción más detallada
  final String detail;

  // Confianza del modelo (0.0 a 1.0)
  final double confidence;

  // Constructor
  const EventItem({
    required this.time,
    required this.title,
    required this.detail,
    required this.confidence,
  });
}
