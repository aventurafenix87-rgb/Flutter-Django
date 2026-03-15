import 'package:flutter/material.dart';
import 'package:webview_flutter/webview_flutter.dart';
import 'package:flutter_tts/flutter_tts.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const MaterialApp(
    home: ArcadeMagicoApp(),
    debugShowCheckedModeBanner: false,
  ));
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
          _speak(message.message);
        },
      )
      ..setNavigationDelegate(
        NavigationDelegate(
          onProgress: (int progress) {
            // Update loading bar.
          },
          onPageStarted: (String url) {},
          onPageFinished: (String url) {
            _injectTtsInterception();
          },
          onWebResourceError: (WebResourceError error) {},
          onNavigationRequest: (NavigationRequest request) {
            return NavigationDecision.navigate;
          },
        ),
      )
      ..loadRequest(Uri.parse('https://arcade-magico.onrender.com')); // URL real o fallback
  }

  Future<void> _initTts() async {
    await _flutterTts.setLanguage("es-ES"); // Ajustar según el idioma del juego
    await _flutterTts.setSpeechRate(0.5);
    await _flutterTts.setVolume(1.0);
    await _flutterTts.setPitch(1.0);
  }

  Future<void> _speak(String text) async {
    if (text.isNotEmpty) {
      await _flutterTts.speak(text);
    }
  }

  void _injectTtsInterception() {
    const String jsCode = """
      (function() {
        if (window.speechSynthesis) {
          const originalSpeak = window.speechSynthesis.speak;
          window.speechSynthesis.speak = function(utterance) {
            if (window.FlutterTtsChannel) {
              window.FlutterTtsChannel.postMessage(utterance.text);
            } else {
              console.warn("FlutterTtsChannel no disponible");
              originalSpeak.call(window.speechSynthesis, utterance);
            }
          };
          console.log("Web Speech API interceptada por Flutter");
        }
      })();
    """;
    _controller.runJavaScript(jsCode);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: WebViewWidget(controller: _controller),
      ),
    );
  }
}
