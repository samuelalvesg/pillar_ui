## Unreleased

The next tag is a prerelease, `v0.1.0-alpha.5`; it carries the **Breaking** changes below.

**Visible behaviour change**

* The floating and glass bottom bars are as wide as their destinations (84 dp each, plus the inner padding), centred, so 2 or 3 destinations make a small pill; the window margins still cap the width, and then labels drop or the bar scrolls as before. `kPillNavBarHeight` is 48 (was 56), the Material touch target.
* With `floating` and `glass`, the content runs behind the bottom bar (`extendBody`), so only the pill is drawn and the area beside it shows the content, with or without blur. Scrollables get the bar's height as bottom padding, so the last item still scrolls clear of it. Hiding the bar (`bottomBarVisible: false`) or switching to the rail runs in two halves of the scaffold's motion duration (300 ms in `AdaptiveNavigationScaffold`, 280 ms in `ShellNavigationScaffold`, the same totals as before): first the pill slides down and fades while the content stays put, then the content's bottom padding shrinks gradually to zero, so a list at its end eases down instead of jumping. Showing runs the same steps backwards, and a flip midway reverses from where it is. While hidden or leaving, the pill takes no taps, focus or screen-reader focus. With reduced motion both steps are a cut. `docked` is unchanged.
* The bottom bar grows with large text by the label's real line height, not its font size, so the label no longer overflows at text scale 3.0.
* The floating and glass rails are attached to the window edge again, full height and square, with no margin and no border. The floating rail keeps its colours and the content starts right at its edge; a soft shade, 8 dp wide, is drawn over the content's leading edge (mirrored in right-to-left, ignored by touch and screen readers), stronger on dark themes (`kFloatingRailShadowWidth`, `kFloatingRailShadowOpacityLight`, `kFloatingRailShadowOpacityDark`, exported). The glass rail has no shade.
* Navigation bars and rails (solid and glass, light and dark) no longer draw a border; the surface, shadow and blur are unchanged. This replaces the softer dark borders and `kSolidDarkNavBorderOpacity` / `kDarkGlassBorderOpacity` (removed).
* The jump shortcuts (`modifier`+1..9) default to `Control` on macOS, where `Option`+digit types symbols in text fields; every other platform keeps `Alt`. `shortcutModifier` is now nullable: `null` (the default) picks the platform modifier, an explicit value still wins. `enableKeyboardShortcuts: false` still turns them off.
* Web: the destinations cycle with `Alt+]` (next) and `Alt+[` (previous). This replaces the earlier `Alt+ArrowRight` / `Alt+ArrowLeft` on web, which are the browser's Forward and Back keys; no Alt+Arrow is bound on web. Native platforms cycle with `Alt+ArrowRight` / `Alt+ArrowLeft` and keep `Ctrl+Tab` / `Ctrl+Shift+Tab`. `enableKeyboardShortcuts: false` still turns every shortcut off.
* With more than 5 destinations (`kMaxBottomBarItems`) both scaffolds use the rail even on a compact width, instead of the scrolling bottom bar. 3 to 5 destinations keep the bottom bar. To keep the old bar, pass at most 5 items.
* `CollapsibleEdgeDrawer` keeps its child mounted when closed: scroll position, typed text and controllers survive a toggle. The closed child is excluded from semantics, focus and touch. Content that relied on being rebuilt on open must now reset itself.
* `AdaptiveNavigationScaffold` with an empty `items` renders a bare frame (app bar, empty body, floating action button) in every build mode, never a `RangeError` or an assertion. With a non-empty `items`, debug builds still assert that `currentIndex` is in range.
* `ShellNavigationScaffold` with an empty `items` renders an empty body; with an out-of-range `currentIndex` it keeps the navigation and shows an empty body. Neither throws.
* Screen readers announce the badge count with the destination ("Notifications, 3 unread"), in the bar and the rail. `AdaptiveNavigationItem.badgeSemanticsLabel` (optional, `String Function(int)`) localises the count; without it the English pattern "N unread" is used.

**Fixed**

* `DeferredWidget`: the retry button no longer trips the `setState() callback argument returned a Future` assertion, so a failed load can be retried.

**New (additive)**

* `floatingBarBottomMargin`: the gap (dp) between the floating or glass pill and the bottom of the safe area, per app. Set it once in `NavigationTheme(floatingBarBottomMargin: ...)` or per scaffold (`AdaptiveNavigationScaffold`, `ShellNavigationScaffold`, `ScrollableBottomNavBar`), where it wins over the theme. The default is `kPillNavBarBottomMargin` (16), so apps that pass nothing see no change. The pill stays above the system gesture inset, the margin counts in the bottom padding the content gets, and it hides and shows with the pill. The docked bar ignores it.
* `WindowClass` and `windowClassFor(width)`: the Material window classes (compact below 600 dp, medium, expanded from 840, large from 1200, extra large from 1600).
* `ListDetailLayout`: a list pane and a detail pane that follow the window class, with an optional supporting pane (extra large only, collapsible) and an `emptyDetail`. One widget tree at every width, so typed text and scroll survive a resize. `decidePanes` holds the per-class decision. `listWidth` (360 dp) and `minDetailWidth` (480 dp) are project choices; `onCloseDetail` runs on Escape on wide windows; F6 / Shift+F6 move focus between panes; the pane dividers and labels are built in. Below 840 dp the detail slides in from the end edge and back out (`AppMotion.medium`, a cut with reduced motion); focus moves to the detail on open and returns to the list row on Back.
* `kExpandedBreakpoint`, `kLargeBreakpoint` and `kExtraLargeBreakpoint` next to `kDefaultRailBreakpoint`.

**Fix**

* With a system bottom inset (gesture bar, home indicator), the content no longer loses its bottom padding when the bottom bar is hidden (`bottomBarVisible: false`, any style) or the rail is showing (any style, both scaffolds). It got 0 and sat under the gesture area; it now gets the inset, and the floating bar's hide eases down to the inset instead of to 0; with `docked` the inset eases in as the bar collapses, so the content moves gradually both ways. In those states the body runs to the window bottom with the inset as padding, also with `docked`. With no inset nothing changes, and a shown docked bar keeps the body above it with no padding, as before.

**Breaking**

* `kFloatingRailMargin` and `kFloatingRailRadius` are removed: the floating rail has neither any more. Code that used them for its own surfaces can use `0` and `BorderRadius.zero`.
* `pubspec.yaml` now requires `flutter: ">=3.50.0"` (it said `>=1.17.0`; the package already needs `material_ui`, which ships with Flutter 3.50). Apps on older Flutter fail at `pub get` instead of at compile time.
* `DeferredWidget` no longer runs `builder` when `loader` throws: it shows an `ErrorContainerWidget` with a retry that re-runs `loader`. It has three new required parameters: `loadingLabel` (spoken name of the spinner), `errorMessage` and `retryLabel`. Migrate by passing the three texts, in your app's language, wherever `DeferredWidget(...)` is built.
* `CollapsibleEdgeDrawer.toggleTooltip` is now a required `String` (it defaulted to `null`, which left the edge tab without a spoken name). Migrate by passing `toggleTooltip: '<your label>'`.
## 0.1.0-alpha.4

**Visible behaviour change**

* With `AppTheme.light/dark`, every `FloatingActionButton` is a pill: the regular, small and large ones become circles (they were rounded squares) and the extended one gets round ends. A `shape` passed to the widget still wins. Colours and sizes do not change.
* With `AppTheme.light/dark`, dialogs are 280 to 560 dp wide (`dialogTheme.constraints`). A `constraints` passed to the dialog still wins, and an app that replaces `dialogTheme` loses the limit. `Dialog.fullscreen` still fills the window.
  * `AlertDialog`, `SimpleDialog` and `Dialog` with wider content are now cut to 560 dp and grow taller; check dialogs with fixed-width content.
  * The calendar mode of `showDateRangePicker` no longer fills a window wider than 560 dp: it is centred, and a tap beside it closes it without a result.
  * The date, time and range pickers that were wider than 560 dp (landscape or large text) are narrower; in some of them the time dial gets smaller.
* With `AppTheme.light/dark`, `SearchBar` and the docked search view are at most 720 dp wide (Flutter's bar stopped at 800 and its view had no maximum); the 360 dp minimum is the Flutter one, and a narrower parent, such as a 320 dp phone, still wins. A parent that forces the width, such as a stretched column or a list, keeps a full-width bar; under it the docked view is 720 dp, aligned with the start of the bar. The full-screen search view does not change.

Bottom sheets (640 dp), popup menus (112 to 280 dp), `MenuAnchor` menus and snack bars keep Flutter's defaults. Snack bars are not limited because `SnackBarThemeData.width` is one fixed width for every window and only works with the floating behaviour.

**New (additive)**

* `DestructiveButtonStyle.filled(context)`, `.text(context)` and `.outlined(context)`: the style of destructive actions on `colorScheme.error`/`onError`, to replace literal reds. The disabled state stays the Material one.

Filled, tonal, outlined, text and elevated buttons are unchanged: Material 3 already draws them as pills.

## 0.1.0-alpha.3

**Visible behaviour change**

* The bar and the rail are **floating** by default; register `NavigationTheme(style: NavigationStyle.docked)` to keep them attached.
* The floating bar is a low pill (56 dp, round ends, label right under the icon), solid, in the colours of the theme.
* The floating rail sits 6 dp from the window edges, with 16 dp corners.
* The selected destination of the floating bar and rail takes the brand colour, a filled icon when given and a soft glow.
* The docked rail uses `colorScheme.surfaceContainer`, the same surface as the bottom bar, with no dividing line.

**New (additive)**

* `NavigationStyle.glass`: the same shape as a glass with blur; optional. `GlassNavTone.dark` (default) or `adaptive`, light in the light theme.
* `FloatingNavSurface` and `GlassNavGlow` are exported, for an app's own bars to match.
* `NavigationTheme` theme extension: one place to choose the style, the blur and the glass tone.
* `AdaptiveNavigationItem.selectedIcon`: a second icon, usually the filled one, for the selected destination.
* `TopBannerController` and `TopBannerHost`: notices that slide down from the top, one at a time, with tones and an optional action; `transient` results replace each other without dropping queued notices.

## 0.1.0-alpha.2

Revisão de UI/UX e acessibilidade (`docs/ui-ux-review.md`).

**Mudanças que alteram o comportamento visível**

* Rail ou barra inferior passa a ser decidido pela **largura** (`railBreakpoint`, padrão 600 dp), não pela orientação. Um tablet em retrato agora usa o rail; uma janela estreita e baixa usa a barra.
* `AppTheme.light` e `AppTheme.dark` usam o mesmo caminho (`ColorScheme.fromSeed` com `brightness`); o claro deixa de trocar `surface` por `Colors.grey[50]`.
* `AppTextTheme`: sem `color` fixo (o `displayLarge` preto quebrava o modo escuro), títulos e corpo na família que o app informar.
* `ErrorContainerWidget`: texto e ícone em `onErrorContainer`, estilo `bodySmall` do tema, região viva para leitor de tela.
* `CollapsibleEdgeDrawer`: aba de 48 dp (era 40) e ícone de 20.
* A barra inferior cresce com a escala de fonte do usuário.
* O destino ativo deixa de ter a pílula: a seleção é só cor, ícone e rótulo em `onSurface` (branco no escuro, preto no claro) e os inativos num cinza (`onSurface` a 68% sobre a superfície, contraste ≥ 4,5:1). O rail também (`useIndicator: false`). O estado continua no leitor de tela (`selected`).

**Novo (aditivo)**

* `extendedRailBreakpoint` nos dois scaffolds: rail com ícone e rótulo lado a lado a partir dessa largura (padrão `null`: rail estreito).
* Teclado: `Tab` percorre a barra e o rail, setas movem o foco, `Enter`/`Espaço` ativam, anel de foco visível só por teclado, `Alt+1` a `Alt+9` selecionam os 9 primeiros destinos (`enableKeyboardShortcuts`, padrão `true`).
* Semântica: item da barra inferior anuncia nome, botão e selecionado; aba do drawer anuncia nome (`toggleTooltip`), botão e expandido.
* `ErrorContainerWidget`: `onRetry` + `retryLabel` opcionais.
* Movimento reduzido: `AppMotion.duration` zera as animações quando o sistema pede; `AnimatedSizeOrCut` evita a asserção do `AnimatedSize` com duração zero.
* Tokens: `AppSpacing`, `AppMotion`, `StatusColors` (sucesso e aviso com par `on*`, contraste ≥ 4,5:1).

* `ShellNavigationScaffold` passa a usar o mesmo rail do `AdaptiveNavigationScaffold` (internamente um só widget): ganha tooltip nos ícones do rail, `extendedRailBreakpoint`, `railBreakpoint` e os atalhos de teclado.

* Atalhos (levados do Bible With Me): `Ctrl+Tab` / `Ctrl+Shift+Tab` ciclam os destinos com volta, `shortcutModifier` (`alt` por padrão, `control` opcional) escolhe a tecla de `1` a `9`, e o escopo de foco do shell guarda o foco quando a tela some.
* `bottomBarVisible` nos dois scaffolds: `false` recolhe a barra inferior (por exemplo, enquanto o cabeçalho de leitura está escondido).
* `AppTheme.light/dark` aceitam `extensions` (extensões de tema de outras bibliotecas) e `fontFamily`.

* Interno: o arquivo de 991 linhas dos scaffolds foi dividido em `lib/src/layouts/` (item, breakpoints, atalhos, rail e corpo, barra inferior, e um arquivo por scaffold). A API pública exportada por `pillar_ui.dart` não mudou.

**Quebra:** `AppTextTheme.textTheme` (Poppins/Inter via `google_fonts`) vira `AppTextTheme.build(headingFamily:, bodyFamily:)` e a dependência `google_fonts` sai do pacote: o app empacota a fonte, o pacote não baixa nada em tempo de execução. Nenhum consumidor conhecido usava o getter.

**Descontinuado:** `AppColors.primaryLight`, `success`, `warning`, `danger`.

## 0.1.0-alpha.1

* Migra de `flutter/material` para `material_ui` (Flutter 3.50). Quem usa o pacote precisa do Flutter 3.50 e passa a receber o `ThemeData` do `material_ui`.
* `AdaptiveNavigationItem` ganha `badgeCount` (`int`, padrão `0`) - contador
  (`Badge.count`) sobre o ícone no rail e na barra inferior.
* `AdaptiveNavigationScaffold` ganha `titleWidget` (`Widget?`) - título
  rico, vence sobre `title` (`String?`) quando os dois são passados.

## 0.0.1

* TODO: Describe initial release.
