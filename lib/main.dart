// Importa Flutter Material (botones, layouts, temas, etc.)
import 'package:flutter/material.dart';

// Importa la pantalla principal de la app
import 'ui/home_screen.dart';

// Importamos los paquetes de terceros
import 'package:media_kit/media_kit.dart';

// ✅ Importa el arrancador del engine
import 'services/engine_process.dart';

// Punto de entrada de la aplicación
Future<void> main() async {
  // ✅ Necesario si vas a hacer cosas antes de runApp (como arrancar procesos)
  WidgetsFlutterBinding.ensureInitialized();

  // Inicializa el MediaKit
  MediaKit.ensureInitialized();

  // ✅ Arranca el motor Python al iniciar la app (en background)
  EngineProcess.ensureStarted();

  // Arranca la app Flutter
  runApp(const FutbolAnalisisApp());
}

// Widget raíz de la aplicación
class FutbolAnalisisApp extends StatelessWidget {
  const FutbolAnalisisApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      // Título de la app (sistema / ventanas)
      title: 'Fútbol Análisis',

      // Quita la etiqueta "DEBUG" de la esquina
      debugShowCheckedModeBanner: false,

      // Tema global de la aplicación
      theme: ThemeData(
        // Usamos Material Design 3
        useMaterial3: true,

        // Color base (verde fútbol)
        colorScheme: ColorScheme.fromSeed(
          seedColor: Colors.green,
        ),
      ),

      // Pantalla inicial de la app
      home: const HomeScreen(),
    );
  }
}
