import 'dart:convert';

import 'package:flutter/services.dart';
import 'package:http/http.dart' as http;
import 'package:material_ui/material_ui.dart';
import 'package:mobile_scanner/mobile_scanner.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:uuid/uuid.dart';

void main() {
  runApp(const VentiladoApp());
}

class VentiladoApp extends StatelessWidget {
  const VentiladoApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Ventilado',
      theme: ThemeData(colorScheme: ColorScheme.fromSeed(seedColor: const Color(0xFF0288D1))),
      home: const ScannerPage(),
    );
  }
}

class ScannerPage extends StatefulWidget {
  const ScannerPage({super.key});

  @override
  State<ScannerPage> createState() => _ScannerPageState();
}

class _ScannerPageState extends State<ScannerPage> {
  static const _windowSize = Size(320, 80); // recuadro de lectura
  static const _beep = MethodChannel('ventilado/beep'); // MainActivity.kt
  final _deviceId = TextEditingController(text: 'ring-001');
  final _url = TextEditingController();
  SharedPreferences? _prefs;
  String _version = '';
  String _lastData = '';
  DateTime _lastTime = DateTime.fromMillisecondsSinceEpoch(0);
  String _status = 'Esperando lectura...';

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final prefs = await SharedPreferences.getInstance();
    final info = await PackageInfo.fromPlatform();
    setState(() {
      _prefs = prefs;
      _version = info.version;
      _deviceId.text = prefs.getString('deviceId') ?? 'ring-001';
      _url.text = prefs.getString('url') ?? '';
    });
  }

  Future<void> _onDetect(BarcodeCapture capture) async {
    for (final b in capture.barcodes) {
      final data = b.rawValue;
      if (data == null) continue;
      final now = DateTime.now();
      // Pausa entre lecturas: 1 s para cualquier código, 2 s para el mismo.
      if (now.difference(_lastTime) < Duration(seconds: data == _lastData ? 2 : 1)) continue;
      _lastData = data;
      _lastTime = now;
      _beep.invokeMethod('beep');
      return _send(data, b.format.name);
    }
  }

  Future<void> _send(String data, String format) async {
    setState(() => _status = 'Enviando: $data');
    try {
      final res = await http
          .post(
            Uri.parse(_url.text.trim()),
            headers: {'Content-Type': 'application/json'},
            body: jsonEncode({
              'deviceId': _deviceId.text.trim(),
              'data': data,
              'format': format,
              'scanId': const Uuid().v4(),
              'timestamp': DateTime.now().toUtc().toIso8601String(),
              'appVersion': _version,
            }),
          )
          .timeout(const Duration(seconds: 10));
      setState(() => _status = 'Enviado: $data (HTTP ${res.statusCode})');
    } catch (e) {
      setState(() => _status = 'Error enviando $data: $e');
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Ventilado')),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(12),
            child: Column(
              children: [
                TextField(
                  controller: _deviceId,
                  decoration: const InputDecoration(labelText: 'ID de dispositivo'),
                  onChanged: (v) => _prefs?.setString('deviceId', v),
                ),
                TextField(
                  controller: _url,
                  keyboardType: TextInputType.url,
                  decoration: const InputDecoration(labelText: 'URL del endpoint'),
                  onChanged: (v) => _prefs?.setString('url', v),
                ),
              ],
            ),
          ),
          Expanded(
            child: LayoutBuilder(
              builder: (context, constraints) => MobileScanner(
                onDetect: _onDetect,
                scanWindow: Rect.fromCenter(
                  center: constraints.biggest.center(Offset.zero),
                  width: _windowSize.width,
                  height: _windowSize.height,
                ),
                overlayBuilder: (context, constraints) => Center(
                  child: Container(
                    width: _windowSize.width,
                    height: _windowSize.height,
                    decoration: BoxDecoration(border: Border.all(color: Colors.white, width: 3)),
                  ),
                ),
              ),
            ),
          ),
          Padding(padding: const EdgeInsets.all(12), child: Text(_status)),
        ],
      ),
    );
  }
}
