import 'package:flutter/gestures.dart';
import 'package:material_ui/material_ui.dart';

import '../themes/app_motion.dart';
import '../widgets/focus_ring.dart';
import 'navigation_item.dart';
import 'navigation_style.dart';

/// Permite arrastar com MOUSE pra rolar (achado real, 2026-07-27) - o
/// `ScrollBehavior` padrão do Flutter só aceita drag por toque/caneta, não
/// mouse, em Web/Desktop. Sem isso, `ScrollableBottomNavBar` (abaixo) rola
/// certinho no celular mas parece "quebrada" no navegador/desktop - os
/// itens que não cabem ficam inacessíveis, sem barra de rolagem visível
/// nem jeito de arrastar com o mouse pra alcançar.
class _MouseDragScrollBehavior extends MaterialScrollBehavior {
  @override
  Set<PointerDeviceKind> get dragDevices => {
    ...super.dragDevices,
    PointerDeviceKind.mouse,
  };
}

/// Barra de navegação inferior rolável horizontalmente - substitui o
/// `NavigationBar` (Material 3) padrão, que divide a largura em partes
/// iguais entre TODOS os itens. Pensada para 3 a 5 destinos: os scaffolds
/// do pacote usam o rail quando há mais de `kMaxBottomBarItems` (a rolagem
/// continua aqui só para fontes grandes e janelas muito estreitas). Cada
/// item usa só a largura que precisa (mínimo [_larguraItem]) e a barra rola
/// se não couber tudo. Seleção marcada preenchendo o retângulo inteiro do
/// item (quadrado sólido), não o indicador "pill" pequeno flutuante do
/// `NavigationBar` padrão.
class ScrollableBottomNavBar extends StatefulWidget {
  const ScrollableBottomNavBar({
    super.key,
    required this.items,
    required this.currentIndex,
    required this.onIndexChanged,
    this.leading,
    this.style = NavigationStyle.docked,
    this.blur = false,
    this.floatingBarBottomMargin,
    double? barHeight,
    double? iconPadding,
    double? labelGap,
    double? labelFontSize,
  }) : assert(floatingBarBottomMargin == null || floatingBarBottomMargin >= 0),
       barHeight =
           barHeight ??
           (style == NavigationStyle.docked
               ? _alturaBarraDefault
               : kPillNavBarHeight),
       iconPadding =
           iconPadding ??
           (style == NavigationStyle.docked ? _iconPaddingDefault : 0),
       labelGap =
           labelGap ?? (style == NavigationStyle.docked ? _labelGapDefault : 0),
       labelFontSize = labelFontSize ?? _labelFontSizeDefault;

  final List<AdaptiveNavigationItem> items;
  final int currentIndex;
  final ValueChanged<int> onIndexChanged;

  /// Conteúdo extra fixo ANTES dos itens (2026-08-14) - mesma altura
  /// da barra ([barHeight]), largura tipo [_larguraItem]. `null`
  /// (default) não muda nada do layout existente.
  final Widget? leading;

  final NavigationStyle style;

  /// Only applies to the floating style.
  final bool blur;

  /// Gap (dp) between the floating or glass pill and the bottom of the safe
  /// area; `null` follows [NavigationTheme.floatingBarBottomMargin]. The
  /// docked bar ignores it.
  final double? floatingBarBottomMargin;

  /// Altura total da barra - default [_alturaBarraDefault]. Reduzir
  /// diminui proporcionalmente o espaço em branco acima do ícone/abaixo
  /// do label (o conteúdo é centralizado verticalmente dentro da altura
  /// total).
  final double barHeight;

  /// Padding vertical do "pill" ao redor do ícone - default
  /// [_iconPaddingDefault]. Reduzir aproxima o ícone das bordas
  /// superior/inferior do item.
  final double iconPadding;

  /// Espaço entre ícone e label - default [_labelGapDefault].
  final double labelGap;

  /// Tamanho da fonte do label - default [_labelFontSizeDefault].
  final double labelFontSize;

  static const double _labelFontSizeDefault = kNavLabelFontSizeDefault;
  static const double _alturaBarraDefault = 64;
  static const double _iconPaddingDefault = 4;
  static const double _labelGapDefault = 4;
  static const double _larguraItem = 84;

  /// Largura mínima pra caber ícone sozinho (sem texto) - abaixo disso nem
  /// ícone-só cabe pra todo mundo, aí sim rola.
  static const double _larguraItemSoIcone = 48;

  @override
  State<ScrollableBottomNavBar> createState() => _ScrollableBottomNavBarState();
}

class _ScrollableBottomNavBarState extends State<ScrollableBottomNavBar> {
  final _scrollController = ScrollController();

  @override
  void didUpdateWidget(covariant ScrollableBottomNavBar oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.currentIndex != widget.currentIndex) {
      _rolarParaSelecionado();
    }
  }

  /// Rola o item selecionado pra dentro da área visível - achado real
  /// (2026-07-27): mesmo com o drag de mouse liberado, se o item ativo
  /// começar fora da tela o usuário não tem pista nenhuma de que a barra
  /// rola, parece só "sumiu".
  void _rolarParaSelecionado() {
    if (!_scrollController.hasClients) return;
    final alvo = (widget.currentIndex * ScrollableBottomNavBar._larguraItem)
        .clamp(0.0, _scrollController.position.maxScrollExtent);
    _scrollController.animateTo(
      alvo,
      duration: AppMotion.duration(context, AppMotion.short),
      curve: AppMotion.emphasized,
    );
  }

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }

  late double _altura = widget.barHeight;

  /// Grows the bar with the user's text scale so the label never clips. The
  /// extra is the growth of the label's line, which is taller than its font
  /// size: growing by the font size alone overflows at large scales.
  double _alturaEfetiva(BuildContext context) {
    final scaler = MediaQuery.textScalerOf(context);
    final growth =
        _labelLineHeight(context, scaler) -
        _labelLineHeight(context, TextScaler.noScaling);
    return widget.barHeight + (growth > 0 ? growth : 0);
  }

  /// The surface's [Material] gives the label `bodyMedium`; the label only
  /// overrides the font size.
  double _labelLineHeight(BuildContext context, TextScaler scaler) {
    final style = (Theme.of(context).textTheme.bodyMedium ?? const TextStyle())
        .copyWith(fontSize: widget.labelFontSize);
    final painter = TextPainter(
      text: TextSpan(text: 'Ag', style: style),
      textDirection: TextDirection.ltr,
      textScaler: scaler,
      maxLines: 1,
    )..layout();
    final height = painter.height;
    painter.dispose();
    return height;
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    _altura = _alturaEfetiva(context);

    return _chrome(
      theme,
      SizedBox(
        height: _altura,
        child: LayoutBuilder(
          builder: (context, constraints) {
            final n = widget.items.length;
            // Largura do `leading` reservada ANTES de dividir entre os
            // itens (2026-08-14) - senão ele "roubaria" espaço que os
            // cálculos abaixo assumem ser só dos itens.
            final larguraLeading = widget.leading != null
                ? ScrollableBottomNavBar._larguraItem
                : 0.0;
            final larguraDisponivel = (constraints.maxWidth - larguraLeading)
                .clamp(0.0, double.infinity);
            final larguraPorItem = n == 0
                ? larguraDisponivel
                : larguraDisponivel / n;

            // Cabe tudo com texto - estica preenchendo a tela (achado
            // real, 2026-07-27: pedido do usuário pra não ficar sempre
            // no modo compacto/rolável quando sobra espaço de verdade).
            // The floating margins must not hide labels at a window width
            // where the docked bar shows them.
            final margens = widget.style == NavigationStyle.docked
                ? 0.0
                : 2 * (kPillNavBarSideMargin + kPillNavBarInset);
            if (n > 0 &&
                (larguraDisponivel + margens) / n >=
                    ScrollableBottomNavBar._larguraItem) {
              return Row(
                children: [
                  if (widget.leading != null) _buildLeading(),
                  for (var i = 0; i < n; i++)
                    Expanded(
                      child: _buildItem(
                        context,
                        widget.items[i],
                        i == widget.currentIndex,
                        () => widget.onIndexChanged(i),
                        mostrarTexto: true,
                      ),
                    ),
                ],
              );
            }

            // Não cabe com texto, mas cabe só ícone - tira o texto e
            // ainda estica preenchendo a tela, sem precisar rolar.
            if (larguraPorItem >= ScrollableBottomNavBar._larguraItemSoIcone) {
              return Row(
                children: [
                  if (widget.leading != null) _buildLeading(),
                  for (var i = 0; i < n; i++)
                    Expanded(
                      child: _buildItem(
                        context,
                        widget.items[i],
                        i == widget.currentIndex,
                        () => widget.onIndexChanged(i),
                        mostrarTexto: false,
                      ),
                    ),
                ],
              );
            }

            // Nem ícone-só cabe pra todo mundo - último recurso, rola.
            // `Listener` captura o scroll da RODA do mouse (vertical por
            // natureza) e redireciona pro eixo horizontal - achado real
            // (2026-07-27): `dragDevices`/`ScrollConfiguration` só libera
            // arrastar clicando, não a rodinha; sem isso a rodinha do
            // mouse simplesmente não faz nada numa `ListView`/
            // `SingleChildScrollView` horizontal.
            // `leading` fica FORA do `SingleChildScrollView` (fixo, não
            // rola junto com os itens) - `Expanded` só na parte rolável.
            return Row(
              children: [
                if (widget.leading != null) _buildLeading(),
                Expanded(
                  child: Listener(
                    onPointerSignal: (event) {
                      if (event is! PointerScrollEvent) return;
                      if (!_scrollController.hasClients) return;
                      final alvo =
                          (_scrollController.offset + event.scrollDelta.dy)
                              .clamp(
                                0.0,
                                _scrollController.position.maxScrollExtent,
                              );
                      _scrollController.jumpTo(alvo);
                    },
                    child: ScrollConfiguration(
                      behavior: _MouseDragScrollBehavior(),
                      child: SingleChildScrollView(
                        controller: _scrollController,
                        scrollDirection: Axis.horizontal,
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            for (var i = 0; i < n; i++)
                              SizedBox(
                                width: ScrollableBottomNavBar._larguraItem,
                                child: _buildItem(
                                  context,
                                  widget.items[i],
                                  i == widget.currentIndex,
                                  () => widget.onIndexChanged(i),
                                  mostrarTexto: true,
                                ),
                              ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }

  Widget _chrome(ThemeData theme, Widget child) {
    if (widget.style == NavigationStyle.docked) {
      return Material(
        color: theme.colorScheme.surfaceContainer,
        elevation: 3,
        child: SafeArea(top: false, child: child),
      );
    }
    final bottomMargin =
        widget.floatingBarBottomMargin ??
        NavigationTheme.of(context).floatingBarBottomMargin;
    // The margin is inside the bar's own height, so the floating slot hands
    // it to the body as bottom padding and hides it with the pill.
    return SafeArea(
      top: false,
      child: Padding(
        padding: EdgeInsets.fromLTRB(
          kPillNavBarSideMargin,
          0,
          kPillNavBarSideMargin,
          bottomMargin,
        ),
        // The pill hugs its destinations, centred; the window width still
        // caps it, and then the layout above drops labels or scrolls.
        child: Center(
          heightFactor: 1,
          child: ConstrainedBox(
            constraints: BoxConstraints(maxWidth: _pillWidth),
            child: FloatingNavSurface(
              blur: widget.blur,
              glass: widget.style == NavigationStyle.glass,
              // Half the height or more: the ends are round.
              borderRadius: const BorderRadius.all(Radius.circular(999)),
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: kPillNavBarInset,
                ),
                child: child,
              ),
            ),
          ),
        ),
      ),
    );
  }

  /// Every destination (and the leading slot) at the labelled item width.
  double get _pillWidth =>
      (widget.items.length + (widget.leading != null ? 1 : 0)) *
          ScrollableBottomNavBar._larguraItem +
      2 * kPillNavBarInset;

  Widget _buildLeading() => SizedBox(
    width: ScrollableBottomNavBar._larguraItem,
    height: _altura,
    child: widget.leading,
  );

  Widget _buildItem(
    BuildContext context,
    AdaptiveNavigationItem item,
    bool selecionado,
    VoidCallback onTap, {
    required bool mostrarTexto,
  }) {
    final theme = Theme.of(context);
    // `theme` is the app's: this context is above the floating surface.
    final vidro = widget.style == NavigationStyle.glass
        ? GlassNavColors.of(context)
        : null;
    final flutuante = widget.style != NavigationStyle.docked;
    final destaque = flutuante
        ? vidro?.accent ?? floatingNavAccent(theme.colorScheme)
        : null;
    final inativo =
        vidro?.inactive ??
        (flutuante
            ? theme.colorScheme.onSurfaceVariant
            : navItemColor(theme.colorScheme, false));
    final corConteudo = selecionado
        ? destaque ?? navItemColor(theme.colorScheme, true)
        : inativo;

    // Sem `width` fixo aqui - quem chama decide: `Expanded` (modo
    // esticado, cabe tudo) preenche o espaço disponível sozinho; modo
    // rolável (abaixo) envolve com `SizedBox(width: _larguraItem)`.
    //
    // A seleção é só de cor (ícone e rótulo), sem fundo: ativo em
    // `onSurface`, inativo em `onSurfaceVariant`. O estado também vai para o
    // leitor de tela (`Semantics.selected`), pois cor sozinha não basta.
    final conteudo = TweenAnimationBuilder<Color?>(
      tween: ColorTween(end: corConteudo),
      duration: AppMotion.duration(context, AppMotion.short),
      builder: (context, cor, _) => SizedBox(
        height: _altura,
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Padding(
              padding: EdgeInsets.symmetric(
                horizontal: 16,
                vertical: widget.iconPadding,
              ),
              child: destaque != null && selecionado
                  ? GlassNavGlow(
                      color: destaque,
                      child: navItemIcon(item, cor: cor, selected: true),
                    )
                  : navItemIcon(item, cor: cor, selected: selecionado),
            ),
            if (mostrarTexto) ...[
              SizedBox(height: widget.labelGap),
              Text(
                item.label,
                style: TextStyle(fontSize: widget.labelFontSize, color: cor),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ],
          ],
        ),
      ),
    );

    // Tooltip (hover no desktop/web, long-press no touch) - mais importante
    // ainda quando `mostrarTexto: false` (modo compacto ícone-só), mas
    // ajuda em qualquer modo.
    return Semantics(
      button: true,
      selected: selecionado,
      child: Tooltip(
        message: item.label,
        excludeFromSemantics: true,
        child: FocusRing(
          borderRadius: BorderRadius.circular(16),
          child: InkWell(
            onTap: onTap,
            child: Semantics(
              label: navItemSemanticLabel(item),
              excludeSemantics: true,
              child: conteudo,
            ),
          ),
        ),
      ),
    );
  }
}
