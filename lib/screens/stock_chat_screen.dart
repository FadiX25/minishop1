import 'dart:async';
import 'dart:convert';
import 'dart:math';

import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;

import '../config/app_config.dart';

class StockAgentException implements Exception {
  final String message;

  const StockAgentException(this.message);

  @override
  String toString() => message;
}

class StockAgentService {
  final String webhookUrl;
  final String apiKey;
  final http.Client _client;
  final String sessionId =
      '${DateTime.now().microsecondsSinceEpoch}-${Random().nextInt(1 << 32)}';

  StockAgentService({
    required this.webhookUrl,
    required this.apiKey,
    http.Client? client,
  }) : _client = client ?? http.Client();

  Future<String> ask(String message) async {
    final uri = Uri.tryParse(webhookUrl);
    if (uri == null || uri.scheme != 'https' || !uri.hasAuthority) {
      throw const StockAgentException(
        'Configurez STOCK_AGENT_WEBHOOK_URL avec une URL HTTPS valide.',
      );
    }
    if (apiKey.trim().isEmpty) {
      throw const StockAgentException(
        'La clé de l’assistant manque pour ce lancement. Dans VS Code, choisissez TeckNo (Mobile), ou relancez avec .\\run_mobile.ps1.',
      );
    }

    final abortTrigger = Completer<void>();
    final abortTimer = Timer(
      const Duration(seconds: 30),
      abortTrigger.complete,
    );
    try {
      final request = http.AbortableRequest(
        'POST',
        uri,
        abortTrigger: abortTrigger.future,
      )
        ..headers.addAll({
          'Content-Type': 'application/json',
          'Accept': 'application/json',
          'x-api-key': apiKey,
        })
        ..body = jsonEncode({'message': message, 'sessionId': sessionId});
      final streamedResponse = await _client.send(request);
      final response = await http.Response.fromStream(streamedResponse);

      if (response.statusCode == 401 || response.statusCode == 403) {
        throw const StockAgentException(
          'Acces refuse. Dans n8n, verifiez l authentification Header Auth du Webhook: le nom d en-tete doit etre x-api-key et sa valeur doit correspondre a STOCK_AGENT_API_KEY.',
        );
      }
      if (response.statusCode != 200) {
        throw StockAgentException(
          'Le serveur de l assistant a repondu (${response.statusCode}).',
        );
      }

      final decoded = jsonDecode(utf8.decode(response.bodyBytes));
      if (decoded is! Map<String, dynamic> ||
          decoded['reply'] is! String ||
          (decoded['reply'] as String).trim().isEmpty) {
        throw const StockAgentException(
          'La reponse de l assistant est invalide.',
        );
      }
      return (decoded['reply'] as String).trim();
    } on http.RequestAbortedException {
      throw const StockAgentException(
        'L assistant depasse le delai maximal de 30 secondes. Reessayez.',
      );
    } on TimeoutException {
      throw const StockAgentException(
        'L assistant depasse le delai maximal de 30 secondes. Reessayez.',
      );
    } on http.ClientException {
      throw const StockAgentException(
        'Impossible de contacter l assistant stock.',
      );
    } on FormatException {
      throw const StockAgentException(
        'Le serveur a renvoye une reponse JSON invalide.',
      );
    } finally {
      abortTimer.cancel();
    }
  }

  void close() => _client.close();
}

class StockChatScreen extends StatefulWidget {
  final StockAgentService? service;

  const StockChatScreen({super.key, this.service});

  @override
  State<StockChatScreen> createState() => _StockChatScreenState();
}

class _StockChatScreenState extends State<StockChatScreen> {
  late final StockAgentService _service;
  final _controller = TextEditingController();
  final _messages = <({String text, bool isUser})>[];
  bool _loading = false;

  @override
  void initState() {
    super.initState();
    _service =
        widget.service ??
        StockAgentService(
          webhookUrl: AppConfig.stockAgentWebhookUrl,
          apiKey: AppConfig.stockAgentApiKey,
        );
  }

  Future<void> _send() async {
    final text = _controller.text.trim();
    if (text.isEmpty || _loading) return;

    _controller.clear();
    setState(() {
      _messages.add((text: text, isUser: true));
      _loading = true;
    });

    String reply;
    try {
      reply = await _service.ask(text);
    } on StockAgentException catch (error) {
      reply = error.message;
    } catch (error) {
      debugPrint('Stock agent request failed: $error');
      reply = "Impossible de contacter l'assistant. Reessayez.";
    }

    if (!mounted) return;
    setState(() {
      _messages.add((text: reply, isUser: false));
      _loading = false;
    });
  }

  @override
  void dispose() {
    _controller.dispose();
    if (widget.service == null) _service.close();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Scaffold(
      appBar: AppBar(title: const Text('Assistant stock')),
      body: SafeArea(
        child: Column(
          children: [
            Expanded(
              child: _messages.isEmpty
                  ? Center(
                      child: Padding(
                        padding: const EdgeInsets.all(24),
                        child: Text(
                          AppConfig.hasStockAgentConfig
                              ? 'Posez une question sur les produits et leur disponibilite.'
                              : 'La clé de l’assistant manque pour ce lancement. Relancez avec le profil TeckNo (Mobile) ou .\\run_mobile.ps1.',
                          textAlign: TextAlign.center,
                          style: TextStyle(color: colors.onSurfaceVariant),
                        ),
                      ),
                    )
                  : ListView.builder(
                      reverse: true,
                      padding: const EdgeInsets.all(12),
                      itemCount: _messages.length,
                      itemBuilder: (context, index) {
                        final message = _messages[_messages.length - 1 - index];
                        return Align(
                          alignment: message.isUser
                              ? Alignment.centerRight
                              : Alignment.centerLeft,
                          child: Container(
                            margin: const EdgeInsets.symmetric(vertical: 4),
                            padding: const EdgeInsets.all(12),
                            constraints: const BoxConstraints(maxWidth: 340),
                            decoration: BoxDecoration(
                              color: message.isUser
                                  ? colors.primaryContainer
                                  : colors.surfaceContainerHighest,
                              borderRadius: BorderRadius.circular(16),
                            ),
                            child: SelectableText(message.text),
                          ),
                        );
                      },
                    ),
            ),
            if (_loading) const LinearProgressIndicator(),
            Padding(
              padding: const EdgeInsets.all(8),
              child: Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _controller,
                      enabled: !_loading,
                      maxLength: 1000,
                      textInputAction: TextInputAction.send,
                      onSubmitted: (_) => _send(),
                      decoration: const InputDecoration(
                        hintText: 'Ex : le Clever C4 est-il disponible ?',
                        border: OutlineInputBorder(),
                        counterText: '',
                      ),
                    ),
                  ),
                  IconButton(
                    tooltip: 'Envoyer',
                    onPressed: _loading ? null : _send,
                    icon: const Icon(Icons.send),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
