import 'dart:io';
import 'dart:async';
import 'engine_api.dart';

class EngineProcess {
  static Process? _proc;
  static Future<void>? _starting;

  static bool get isRunning => _proc != null;

  static Future<void> ensureStarted() {
    _starting ??= _ensureStartedImpl();
    return _starting!;
  }

  static Future<void> _ensureStartedImpl() async {
    // 1) Si ya responde, no hagas nada.
    try {
      await EngineApi.ping();
      return;
    } catch (_) {}

    // 2) Carpeta donde está el .exe de tu app
    final appExe = File(Platform.resolvedExecutable);
    final appDir = appExe.parent.path;

    // 3) PRIMERO: intenta arrancar el motor empaquetado (ONEDIR) junto a la app
    //    Release\
    //      futbol_analisis.exe
    //      futbol_engine\
    //        futbol_engine.exe
    final bundledEngine = File(_join(_join(appDir, 'futbol_engine'), 'futbol_engine.exe'));


    if (Platform.isWindows && bundledEngine.existsSync()) {
      await _startProcess(bundledEngine.path, const [], workingDirectory: null);
      await _waitUntilReadyOrThrow();
      return;
    }

    // 4) Fallback DEV: usa la carpeta engine del proyecto (para desarrollo)
    // Nota: aquí lo dejamos como antes para que en dev siga funcionando.
    final engineDir = Directory('engine');
    if (!engineDir.existsSync()) {
      _starting = null;
      throw Exception(
        'No se encuentra el motor.\n'
            'Falta futbol_engine\\futbol_engine.exe junto a la app o la carpeta engine en modo dev.\n'
            'Esperado: ${_join(_join(appDir, "futbol_engine"), "futbol_engine.exe")}',
      );
    }

    final pythonExe = _resolvePythonExecutable(engineDir);

    await _startProcess(
      pythonExe,
      ['run_engine.py'],
      workingDirectory: engineDir.path,
    );

    await _waitUntilReadyOrThrow();
  }

  static Future<void> _startProcess(
      String executable,
      List<String> args, {
        String? workingDirectory,
      }) async {
    try {
      _proc = await Process.start(
        executable,
        args,
        workingDirectory: workingDirectory,
        mode: ProcessStartMode.detachedWithStdio,
      );

      _proc!.stdout
          .transform(SystemEncoding().decoder)
          .listen((d) => stdout.write('[ENGINE] $d'));

      _proc!.stderr
          .transform(SystemEncoding().decoder)
          .listen((d) => stderr.write('[ENGINE][ERR] $d'));
    } catch (e) {
      _proc = null;
      _starting = null;
      throw Exception('No se pudo arrancar el motor con "$executable": $e');
    }
  }

  static Future<void> _waitUntilReadyOrThrow() async {
    final deadline = DateTime.now().add(const Duration(seconds: 20));
    while (DateTime.now().isBefore(deadline)) {
      try {
        await EngineApi.ping();
        return;
      } catch (_) {
        await Future.delayed(const Duration(milliseconds: 300));
      }
    }
    stop();
    _starting = null;
    throw Exception('El motor no arrancó a tiempo.');
  }

  static String _resolvePythonExecutable(Directory engineDir) {
    final isWindows = Platform.isWindows;

    final venvPython = isWindows
        ? File('${engineDir.path}\\\.venv\\Scripts\\python.exe')
        : File('${engineDir.path}/.venv/bin/python');

    if (venvPython.existsSync()) return venvPython.path;

    if (!isWindows) return 'python3';
    return 'python';
  }

  static String _join(String a, String b) {
    final sep = Platform.pathSeparator;
    if (a.endsWith(sep)) return '$a$b';
    return '$a$sep$b';
  }

  static void stop() {
    try {
      _proc?.kill(ProcessSignal.sigterm);
    } catch (_) {}
    _proc = null;
    _starting = null;
  }
}
