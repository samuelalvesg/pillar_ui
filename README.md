# pillar_ui

Componentes de UI Flutter compartilhados entre os apps do ecossistema
`pillar_*` (Symmetris e outros projetos, ex. `sound_mixer_ui_app`) -
navegação responsiva, tema padrão e widgets utilitários reusados em
mais de um app.

## Conteúdo

### Layouts (`lib/src/layouts/`)

- **`AdaptiveNavigationScaffold`** - shell de navegação responsivo:
  `NavigationRail` lateral em paisagem, `ScrollableBottomNavBar`
  rolável embaixo em retrato, com transição animada entre os dois.
  Aceita `titleWidget` (`Widget?`, vence sobre `title` string) pra
  plugar uma barra de status rica e persistente acima de todas as
  abas.
- **`ShellNavigationScaffold`** - mesmo padrão visual, mas integrado
  diretamente ao `StatefulShellRoute` do GoRouter (`navigationShell`
  como corpo gerenciado pelo roteador em vez de lista de telas).
- **`ScrollableBottomNavBar`** - barra de navegação inferior rolável
  horizontalmente (substitui o `NavigationBar` padrão do Material, que
  divide a largura igualmente entre todos os itens e fica ilegível
  com muitas abas).

### Temas (`lib/src/themes/`)

- `app_colors.dart`/`app_text_theme.dart`/`app_theme.dart` - paleta e
  tipografia padrão compartilhadas.

### Widgets (`lib/src/widgets/`)

- **`ErrorContainerWidget`** - card de erro padronizado.
- **`DeferredWidget`** - wrapper pra carregamento tardio de telas (spinner com `loadingLabel`; falha mostra `errorMessage` com retry `retryLabel`)
  pesadas (`deferred as`), reduz o bundle inicial.

## Acessibilidade e teclado

- O destino ativo é indicado só pela cor (ativo `onSurface`, inativo cinza), sem pílula; o leitor de tela recebe `selected`.
- `Tab` percorre a barra inferior ou o rail, as setas movem o foco entre os destinos, `Enter` e `Espaço` ativam; o anel de foco aparece só na navegação por teclado.
- `Alt+]` e `Alt+[` ciclam os destinos na web (o navegador reserva `Alt+←`/`Alt+→` para voltar/avançar e `Ctrl+Tab` para as abas); nas plataformas nativas, `Alt+→`/`Alt+←` ou `Ctrl+Tab`/`Ctrl+Shift+Tab`; `Alt+1` a `Alt+9` (ou `Ctrl+1` a `Ctrl+9` com `shortcutModifier: NavigationShortcutModifier.control`) pulam direto. `enableKeyboardShortcuts: false` desliga. O padrão é `Alt` porque os navegadores reservam `Ctrl+número`; no macOS o padrão é `Control`, porque `Option+número` digita símbolos nos campos de texto.
- Textos de tooltip e de ação (`toggleTooltip` do drawer, `retryLabel` do erro) vêm do app: o pacote não fixa idioma.
- Com "reduzir movimento" ligado no sistema, as transições viram corte seco.

## Navegação na 0.1.0-alpha.3

A barra e o rail são flutuantes por padrão. O estilo se escolhe no tema, em um lugar só:

| Estilo | Como escolher |
|---|---|
| Sólido, nas cores do tema (padrão): barra em pílula baixa sobre o conteúdo, da largura dos itens; rail preso à lateral, reto, com sombra leve do lado do conteúdo | nada a fazer |
| Vidro com desfoque | `NavigationTheme(style: NavigationStyle.glass)` |
| Preso à borda, como antes | `NavigationTheme(style: NavigationStyle.docked)` |

```dart
AppTheme.light(extensions: const [
  NavigationTheme(style: NavigationStyle.docked),
]);
```

- Esconder ou mostrar a barra flutuante (`bottomBarVisible`) muda aos poucos o espaço inferior que o conteúdo recebe (`MediaQuery.padding.bottom`). Isso muda as métricas de rolagem e pode mover a lista sozinha, por exemplo num texto curto parado no fim. Quem esconde a barra conforme a rolagem deve tratar como intenção do usuário só o arrasto (`ScrollUpdateNotification.dragDetails != null` ou `UserScrollNotification`), nunca uma mudança de métricas nem uma rolagem feita pelo app (`jumpTo`/`animateTo`, rolagem automática); senão a barra abre e fecha sozinha.
- Distância da pílula até a borda de baixo: `NavigationTheme(floatingBarBottomMargin: 11)` vale para o app inteiro; `floatingBarBottomMargin` no scaffold vence o tema. O padrão é 16 (`kPillNavBarBottomMargin`), então quem não passa nada não vê mudança. A distância conta a partir da área segura (a pílula nunca entra na faixa de gestos do sistema), entra no espaço inferior que o conteúdo recebe e some junto com a barra. O estilo `docked` ignora.
- Rótulos da barra inferior: até uns 12 caracteres. Cada destino tem 84 dp; um rótulo mais longo termina em reticências, e o nome completo continua no tooltip e no leitor de tela.
- `AdaptiveNavigationItem.selectedIcon` define o ícone preenchido do destino selecionado.
- `TopBannerHost` e `TopBannerController` mostram avisos no topo da tela.
- O custo de quadro do desfoque não foi medido.

## Consumidores e o que muda na 0.1.0-alpha.2

Conferido em 2026-11-22 rodando os testes de cada consumidor contra esta versão (por `dependency_overrides` local, sem mexer nos repos):

| Consumidor | API que usa | Resultado |
|---|---|---|
| Symmetris-frontend (`pillar_home`, `pillar_auth`, `symmetris_shell`) | `ShellNavigationScaffold` com `navBarHeight`/`navLabelFontSize`/`navRailMinWidth`, `AdaptiveNavigationItem`, `ErrorContainerWidget`, `AppTheme.light()/dark()` | 97 + 68 + 6 testes passam |
| sound_mixer_ui | `AdaptiveNavigationScaffold` com `highlightIndex: -1`, `navLeading`, `hideAppBar`, `titleWidget` | 232 passam; 4 já falhavam antes (mesmas 4 com a versão fixada no lock) |
| Bible With Me | `ShellNavigationScaffold` com `bottomBarVisible`, `shortcutModifier: control` | suíte inteira passa |

O que o consumidor percebe ao atualizar: rail a partir de 600 dp de largura (tablet em retrato passa a ter rail), seleção só por cor, aba do drawer de 48 dp, tema claro sem o fundo cinza e atalhos de teclado ligados (`enableKeyboardShortcuts: false` desliga). Quem importava `AppTextTheme.textTheme` precisa migrar para `AppTextTheme.build`.

## Uso

Dependência git (sem publicação no pub.dev ainda):

```yaml
dependencies:
  pillar_ui:
    git:
      url: https://github.com/samuelalvesg/pillar_ui.git
      ref: v0.1.0-alpha.3   # tag SemVer (ver CHANGELOG.md); evite `main`, o pubspec.lock do app fixa o commit e fica velho
```

```dart
import 'package:pillar_ui/pillar_ui.dart';
```

## Licença

[MIT](LICENSE).

## ListDetailLayout

List and detail panes that follow the width the layout gets (not the device).
The route decides the open detail; the caller never checks the width.

```dart
ListDetailLayout(
  listLabel: 'Pessoas',
  detailLabel: 'Detalhe da pessoa',
  list: PeopleList(selectedId: id),            // highlights the selected row
  detail: id == null ? null : PersonPage(id),  // from the route
  emptyDetail: const Text('Escolha uma pessoa na lista.'),
  onCloseDetail: () => context.go('/people'),  // Esc on wide windows
)
```

- Below 840 dp: one pane (the detail when given, else the list). From 840 dp: list (360 dp) beside the detail (at least 480 dp); from 1600 dp an optional collapsible `supporting` pane.
- On one pane the detail slides in from the end edge (280 ms) and Back slides it out; with reduced motion it is a cut. Focus moves to the detail on open and returns to the list row that had it on Back.
- One widget tree: hidden panes stay built, so scroll and typed text survive a resize and Back restores the list as it was.
- F6 / Shift+F6 move focus between panes; each pane is a labelled group.
