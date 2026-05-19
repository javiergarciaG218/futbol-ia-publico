// Widgets básicos de Flutter
import 'package:flutter/material.dart';

// Modelo de eventos
import '../models/event_item.dart';

// Servicio de motor Python
import '../services/engine_api.dart';

// Servicio de file picker
import 'package:file_picker/file_picker.dart';

// Servicio de motor local
import '../services/engine_process.dart';

// Pantalla principal (Stateful porque cambia con botones)
class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  bool isLive = false;
  bool isAnalyzing = false;

  // ✅ Estado del motor (VITAL)
  bool engineReady = false;
  bool engineStarting = true;

  String? engineError;

  String? videoPath;

  @override
  void dispose() {
    EngineProcess.stop(); // ✅ mata el proceso python
    super.dispose();
  }


  @override
  void initState() {
    super.initState();
    _startEngine();
  }

  Future<void> _startEngine() async {
    setState(() {
      engineStarting = false;
      engineReady = true;
      engineError = null;
    });

    try {
      await EngineProcess.ensureStarted();

      if (!mounted) return;
      setState(() {
        engineStarting = false;
        engineReady = true;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        engineStarting = false;
        engineReady = false;
        engineError = e.toString();
      });

      // Muestra error en pantalla
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('No se pudo arrancar el motor: $e')),
      );
    }
  }

  // Datos de ejemplo (luego vendrán del motor Python)
  List<EventItem> events = [
    const EventItem(
      time: Duration(minutes: 3, seconds: 12),
      title: 'Pérdida (posible)',
      detail: 'Pérdida en zona central tras pase arriesgado',
      confidence: 0.72,
    ),
    const EventItem(
      time: Duration(minutes: 7, seconds: 41),
      title: 'Tiro (posible)',
      detail: 'Disparo desde fuera del área',
      confidence: 0.64,
    ),
    const EventItem(
      time: Duration(minutes: 12, seconds: 5),
      title: 'Transición defensiva',
      detail: 'Equipo partido: distancia líneas alta',
      confidence: 0.81,
    ),
  ];

  String formatTime(Duration d) {
    final mm = d.inMinutes.remainder(60).toString().padLeft(2, '0');
    final ss = d.inSeconds.remainder(60).toString().padLeft(2, '0');
    return '$mm:$ss';
  }

  Future<void> onImportVideo() async {
    final result = await FilePicker.platform.pickFiles(
      type: FileType.custom,
      allowedExtensions: ['mp4', 'mov', 'mkv', 'avi'],
    );

    if (result == null || result.files.single.path == null) return;

    setState(() {
      videoPath = result.files.single.path!;
    });

    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('Vídeo cargado: ${result.files.single.name}')),
    );
  }

  Future<void> onToggleLive() async {
    setState(() => isLive = !isLive);
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          isLive ? 'Modo directo activado' : 'Modo directo desactivado',
        ),
      ),
    );
  }

  Future<void> onAnalyze() async {
    setState(() => isAnalyzing = true);

    try {
      // ✅ VITAL: garantiza motor arrancado antes de ping/analyze
      await EngineProcess.ensureStarted();

      // 1) Comprueba que el motor está vivo
      await EngineApi.ping();

      // 2) Pide análisis al motor
      final source = videoPath ?? 'demo';
      final newEvents = await EngineApi.analyze(source: source);

      // 3) Actualiza UI con los eventos reales
      setState(() {
        events = newEvents;
      });

      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Eventos recibidos del motor ✅')),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Error conectando con el motor: $e')),
      );
    } finally {
      if (mounted) setState(() => isAnalyzing = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Fútbol Análisis (Local)'),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 12),
            child: Center(
              child: _StatusPill(
                // ✅ Estado real del motor
                text: isAnalyzing
                    ? 'Analizando...'
                    : (engineStarting
                    ? 'Arrancando motor...'
                    : (engineReady ? 'Motor listo' : 'Motor error')),
                isOn: isAnalyzing || engineReady,
              ),
            ),
          ),
        ],
      ),
      body: Padding(
        padding: const EdgeInsets.all(12),
        child: Row(
          children: [
            // Panel izquierdo: “video”
            Expanded(
              flex: 7,
              child: Column(
                children: [
                  Expanded(
                    child: _VideoPlaceholder(
                      isLive: isLive,
                      videoPath: videoPath,
                    ),
                  ),
                  const SizedBox(height: 12),
                  _ControlsBar(
                    isLive: isLive,
                    isAnalyzing: isAnalyzing,
                    engineReady: engineReady, // ✅ VITAL
                    onImportVideo: onImportVideo,
                    onToggleLive: onToggleLive,
                    onAnalyze: onAnalyze,
                  ),
                ],
              ),
            ),
            const SizedBox(width: 12),
            // Panel derecho: eventos
            Expanded(
              flex: 4,
              child: _EventsPanel(
                events: events,
                formatTime: formatTime,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _VideoPlaceholder extends StatelessWidget {
  final bool isLive;
  final String? videoPath; // ✅ ruta del vídeo (puede ser null)

  const _VideoPlaceholder({
    required this.isLive,
    required this.videoPath,
  });

  @override
  Widget build(BuildContext context) {
    // Si hay vídeo, mostramos solo el nombre del archivo
    final fileName =
    (videoPath == null) ? null : videoPath!.split(RegExp(r'[\\/]+')).last;

    return Container(
      decoration: BoxDecoration(
        color: Colors.black12,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.black12),
      ),
      child: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(isLive ? Icons.videocam : Icons.movie, size: 56),
            const SizedBox(height: 10),

            // Título principal
            Text(
              isLive
                  ? 'Vista en directo (placeholder)'
                  : (videoPath == null ? 'No hay vídeo cargado' : 'Vídeo cargado'),
              style: Theme.of(context).textTheme.titleMedium,
            ),

            const SizedBox(height: 6),

            // Subtexto informativo
            Text(
              isLive
                  ? 'Aquí luego va la cámara/stream'
                  : (fileName == null
                  ? 'Pulsa “Importar vídeo”'
                  : 'Archivo: $fileName'),
            ),

            const SizedBox(height: 10),
            const Text('Aquí luego va el reproductor + overlays'),
          ],
        ),
      ),
    );
  }
}

class _ControlsBar extends StatelessWidget {
  final bool isLive;
  final bool isAnalyzing;

  // ✅ VITAL: para bloquear Analizar hasta que el motor esté listo
  final bool engineReady;

  final Future<void> Function() onImportVideo;
  final Future<void> Function() onToggleLive;
  final Future<void> Function() onAnalyze;

  const _ControlsBar({
    required this.isLive,
    required this.isAnalyzing,
    required this.engineReady, // ✅ nuevo
    required this.onImportVideo,
    required this.onToggleLive,
    required this.onAnalyze,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: FilledButton.icon(
            onPressed: (isAnalyzing || isLive || !engineReady) ? null : onAnalyze,
            icon: const Icon(Icons.upload_file),
            label: const Text('Importar vídeo'),
          ),
        ),
        const SizedBox(width: 10),

        // Botón AnaliZar
        Expanded(
          child: FilledButton.tonalIcon(
            // ✅ VITAL: no dejes analizar si el motor no está listo
            onPressed: (isAnalyzing || isLive || !engineReady) ? null : onAnalyze,
            icon: isAnalyzing
                ? const SizedBox(
              width: 18,
              height: 18,
              child: CircularProgressIndicator(strokeWidth: 2),
            )
                : const Icon(Icons.analytics),
            label: Text(isAnalyzing ? 'Analizando...' : 'Analizar'),
          ),
        ),
      ],
    );
  }
}

class _EventsPanel extends StatelessWidget {
  final List<EventItem> events;
  final String Function(Duration) formatTime;

  const _EventsPanel({
    required this.events,
    required this.formatTime,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.black12),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Eventos', style: Theme.of(context).textTheme.titleLarge),
          const SizedBox(height: 8),
          Expanded(
            child: ListView.separated(
              itemCount: events.length,
              separatorBuilder: (_, __) => const Divider(height: 14),
              itemBuilder: (context, i) {
                final e = events[i];
                return ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: _TimeChip(text: formatTime(e.time)),
                  title: Text(e.title),
                  subtitle: Text(e.detail),
                  trailing: _ConfidencePill(value: e.confidence),
                  onTap: () {
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: Text(
                          'Ir a ${formatTime(e.time)} (pendiente de reproductor)',
                        ),
                      ),
                    );
                  },
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

class _TimeChip extends StatelessWidget {
  final String text;
  const _TimeChip({required this.text});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 64,
      alignment: Alignment.center,
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(999),
        color: Colors.black12,
      ),
      child: Text(text, style: const TextStyle(fontFeatures: [])),
    );
  }
}

class _ConfidencePill extends StatelessWidget {
  final double value;
  const _ConfidencePill({required this.value});

  @override
  Widget build(BuildContext context) {
    final percent = (value * 100).round();
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: Colors.black12),
      ),
      child: Text('$percent%'),
    );
  }
}

class _StatusPill extends StatelessWidget {
  final String text;
  final bool isOn;
  const _StatusPill({required this.text, required this.isOn});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(999),
        color: isOn ? Colors.green.withOpacity(0.15) : Colors.black12,
        border: Border.all(color: Colors.black12),
      ),
      child: Text(text),
    );
  }
}
