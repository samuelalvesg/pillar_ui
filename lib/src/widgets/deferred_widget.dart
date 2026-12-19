/// ==============================================
/// Symmetris - Plataforma Multiutilidades
/// ==============================================
///
/// Arquivo: deferred_widget.dart
/// Módulo: Packages / UI
/// Descrição:
///
/// Autor: Equipe Symmetris
/// Criado: 25/04/2026
/// Última Modificação: 25/04/2026
///
/// Dependências:
///
/// Premissas:
///   ✅
///
/// Edge Cases Conhecidos:
///   ⚠️
/// ==============================================

import 'package:material_ui/material_ui.dart';

import 'error_container_widget.dart';

/// Loads a deferred library, then shows [builder]. While loading it shows a
/// labelled spinner; when [loader] fails it shows an [ErrorContainerWidget]
/// with a retry action instead of running [builder]. All texts come from the
/// caller so the package fixes no language.
class DeferredWidget extends StatefulWidget {
  final Future<void> Function() loader;
  final Widget Function() builder;

  /// Spoken name of the loading spinner.
  final String loadingLabel;

  /// Message shown when [loader] fails.
  final String errorMessage;

  /// Label of the retry button shown with [errorMessage].
  final String retryLabel;

  const DeferredWidget({
    super.key,
    required this.loader,
    required this.builder,
    required this.loadingLabel,
    required this.errorMessage,
    required this.retryLabel,
  });

  @override
  State<DeferredWidget> createState() => _DeferredWidgetState();
}

class _DeferredWidgetState extends State<DeferredWidget> {
  Future<void>? _future;

  @override
  void initState() {
    super.initState();
    // Inicia o carregamento da biblioteca assim que o widget entra na árvore
    _future = widget.loader();
  }

  void _retry() {
    // Block body: an arrow `=> _future = ...` would hand the Future back to
    // setState, which asserts.
    setState(() {
      _future = widget.loader();
    });
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder(
      future: _future,
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return Scaffold(
            body: Center(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: ErrorContainerWidget(
                  errorMessage: widget.errorMessage,
                  onRetry: _retry,
                  retryLabel: widget.retryLabel,
                ),
              ),
            ),
          );
        }
        if (snapshot.connectionState == ConnectionState.done) {
          return widget.builder();
        }
        return Scaffold(
          body: Center(
            child: CircularProgressIndicator(
              semanticsLabel: widget.loadingLabel,
            ),
          ),
        );
      },
    );
  }
}
