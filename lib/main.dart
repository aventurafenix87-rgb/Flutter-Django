import 'package:flutter/material.dart';
import 'package:webview_flutter/webview_flutter.dart';
import 'package:flutter_tts/flutter_tts.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(
    const MaterialApp(
      home: ArcadeMagicoApp(),
      debugShowCheckedModeBanner: false,
    ),
  );
}

class ArcadeMagicoApp extends StatefulWidget {
  const ArcadeMagicoApp({super.key});

  @override
  State<ArcadeMagicoApp> createState() => _ArcadeMagicoAppState();
}

class _ArcadeMagicoAppState extends State<ArcadeMagicoApp> {
  late final WebViewController _controller;
  final FlutterTts _flutterTts = FlutterTts();

  @override
  void initState() {
    super.initState();
    _initTts();

    _controller = WebViewController()
      ..setJavaScriptMode(JavaScriptMode.unrestricted)
      ..setBackgroundColor(const Color(0x00000000))
      ..addJavaScriptChannel(
        'FlutterTtsChannel',
        onMessageReceived: (JavaScriptMessage message) {
          debugPrint("TTS Message received: ${message.message}");
          if (message.message == "__CANCEL__") {
            _flutterTts.stop();
          } else {
            _speak(message.message);
          }
        },
      )
      ..setNavigationDelegate(
        NavigationDelegate(
          onProgress: (int progress) {
            // Update loading bar.
          },
          onPageStarted: (String url) {
            debugPrint("Page started loading: $url");
          },
          onPageFinished: (String url) {
            debugPrint("Page finished loading: $url");
            _injectTtsInterception();
          },
          onWebResourceError: (WebResourceError error) {
            debugPrint("Web Resource Error: ${error.description}");
          },
          onNavigationRequest: (NavigationRequest request) {
            return NavigationDecision.navigate;
          },
        ),
      )
      ..loadRequest(
        Uri.parse('https://djangojuegos.onrender.com'),
      ); // URL real o fallback
  }

  Future<void> _initTts() async {
    await _flutterTts.setLanguage("es-ES");
    await _flutterTts.setSpeechRate(0.5);
    await _flutterTts.setVolume(1.0);
    await _flutterTts.setPitch(1.0);
    debugPrint("TTS Initialized");
  }

  Future<void> _speak(String text) async {
    if (text.isNotEmpty) {
      debugPrint("Speaking: $text");
      await _flutterTts.speak(text);
    }
  }

  void _injectTtsInterception() {
    const String jsCode = """
      (function() {
        console.log("Iniciando intercepción de TTS...");
        
        if (window.speechSynthesis) {
          // Interceptar speak
          const originalSpeak = window.speechSynthesis.speak;
          window.speechSynthesis.speak = function(utterance) {
            console.log("Speak interceptado: " + utterance.text);
            if (window.FlutterTtsChannel) {
              window.FlutterTtsChannel.postMessage(utterance.text);
            } else {
              console.warn("FlutterTtsChannel no disponible, usando fallback");
              originalSpeak.call(window.speechSynthesis, utterance);
            }
          };

          // Interceptar cancel
          const originalCancel = window.speechSynthesis.cancel;
          window.speechSynthesis.cancel = function() {
            console.log("Cancel interceptado");
            if (window.FlutterTtsChannel) {
              window.FlutterTtsChannel.postMessage("__CANCEL__");
            }
            originalCancel.call(window.speechSynthesis);
          };

          console.log("Web Speech API interceptada por Flutter exitosamente");
        } else {
          console.error("window.speechSynthesis no disponible en este navegador");
        }
      })();
    """;
    _controller.runJavaScript(jsCode);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(child: WebViewWidget(controller: _controller)),
    );
  }
}
