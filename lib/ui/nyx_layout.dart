import 'package:flutter/widgets.dart';

import 'nyx_theme.dart';

const _illustration = 'assets/nyx/location.png';

/// Décor discret, sans interception des événements ni défilement parasite.
class NyxBackdrop extends StatelessWidget {
  const NyxBackdrop({super.key, required this.child});
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [NyxColors.background, NyxColors.backgroundEnd],
        ),
      ),
      child: SizedBox.expand(child: child),
    );
  }
}

/// Surface des formulaires, des résumés et des groupes de contrôles.
class NyxPanel extends StatelessWidget {
  const NyxPanel({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(18),
  });
  final Widget child;
  final EdgeInsetsGeometry padding;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [NyxColors.raised, NyxColors.surface],
        ),
        border: Border.all(color: NyxColors.border),
        borderRadius: BorderRadius.circular(18),
        boxShadow: const [
          BoxShadow(color: Color(0x14142B49), blurRadius: 18, offset: Offset(0, 6)),
        ],
      ),
      child: Padding(padding: padding, child: child),
    );
  }
}

class NyxIllustration extends StatelessWidget {
  const NyxIllustration({super.key, this.fit = BoxFit.contain});
  final BoxFit fit;

  @override
  Widget build(BuildContext context) => Image.asset(
    _illustration,
    fit: fit,
    alignment: Alignment.centerRight,
    excludeFromSemantics: true,
    errorBuilder: (context, error, stack) => const SizedBox.expand(),
  );
}

class _Entrance extends StatelessWidget {
  const _Entrance({required this.child});
  final Widget child;

  @override
  Widget build(BuildContext context) {
    if (MediaQuery.disableAnimationsOf(context)) return child;
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: 1),
      duration: const Duration(milliseconds: 360),
      curve: Curves.easeOutCubic,
      child: child,
      builder: (context, value, child) => Transform.translate(
        offset: Offset(0, (1 - value) * 10),
        child: Opacity(opacity: value, child: child),
      ),
    );
  }
}

/// Le formulaire existant est conservé intégralement comme enfant.
/// Le scroll reste disponible pour le clavier et la configuration initiale.
class NyxAuthLayout extends StatelessWidget {
  const NyxAuthLayout({
    super.key,
    required this.child,
    this.setup = false,
  });
  final Widget child;
  final bool setup;

  @override
  Widget build(BuildContext context) {
    return NyxBackdrop(
      child: SafeArea(
        child: LayoutBuilder(
          builder: (context, constraints) {
            final wide = constraints.maxWidth >= 900;
            final maxForm = setup ? 460.0 : 440.0;
            final inset = constraints.maxWidth < 380 ? 16.0 : 26.0;
            final form = ConstrainedBox(
              constraints: BoxConstraints(maxWidth: maxForm),
              child: _Entrance(
                child: NyxPanel(
                  padding: EdgeInsets.all(inset),
                  child: child,
                ),
              ),
            );
            return SingleChildScrollView(
              padding: EdgeInsets.all(wide ? 32 : 14),
              child: ConstrainedBox(
                constraints: BoxConstraints(
                  minHeight: (constraints.maxHeight - (wide ? 64 : 28))
                      .clamp(0.0, double.infinity).toDouble(),
                ),
                child: Center(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 1280),
                    child: wide
                        ? Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Expanded(
                                child: ClipRRect(
                                  borderRadius: BorderRadius.circular(26),
                                  child: const AspectRatio(
                                    aspectRatio: 1.78,
                                    child: ColoredBox(color: NyxColors.hero, child: NyxIllustration()),
                                  ),
                                ),
                              ),
                              const SizedBox(width: 30),
                              SizedBox(width: maxForm, child: form),
                            ],
                          )
                        : Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              ConstrainedBox(
                                constraints: BoxConstraints(maxWidth: maxForm),
                                child: const AspectRatio(
                                  aspectRatio: 1.95,
                                  child: ClipRRect(
                                    borderRadius: BorderRadius.all(Radius.circular(16)),
                                    child: ColoredBox(color: NyxColors.hero, child: NyxIllustration()),
                                  ),
                                ),
                              ),
                              const SizedBox(height: 12),
                              form,
                            ],
                          ),
                  ),
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}

class NyxWelcome extends StatelessWidget {
  const NyxWelcome({
    super.key,
    required this.greeting,
    required this.role,
  });
  final String greeting;
  final String role;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, box) {
        final compact = box.maxWidth < 650;
        final label = Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Row(
              children: [
                const DecoratedBox(
                  decoration: BoxDecoration(
                    color: NyxColors.heroAccent,
                    borderRadius: BorderRadius.all(Radius.circular(4)),
                  ),
                  child: SizedBox(width: 7, height: 24),
                ),
                const SizedBox(width: 10),
                Flexible(
                  child: Text(
                    role,
                    style: const TextStyle(
                      color: NyxColors.heroAccent,
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),
            Text(
              greeting,
              style: TextStyle(
                color: NyxColors.heroText,
                fontSize: compact ? 25 : 32,
                fontWeight: FontWeight.w700,
                height: 1.16,
              ),
            ),
          ],
        );
        return DecoratedBox(
          decoration: BoxDecoration(
            color: NyxColors.hero,
            border: Border.all(color: NyxColors.heroBorder),
            borderRadius: BorderRadius.circular(22),
          ),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(22),
            child: compact
                ? Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Padding(
                        padding: const EdgeInsets.fromLTRB(20, 22, 20, 0),
                        child: label,
                      ),
                      const SizedBox(
                        height: 152,
                        child: NyxIllustration(),
                      ),
                    ],
                  )
                : ConstrainedBox(
                    constraints: const BoxConstraints(minHeight: 184),
                    child: Row(
                      children: [
                        Flexible(
                          flex: 5,
                          child: Padding(
                            padding: const EdgeInsets.all(30),
                            child: label,
                          ),
                        ),
                        const Expanded(
                          flex: 6,
                          child: SizedBox(height: 184, child: NyxIllustration()),
                        ),
                      ],
                    ),
                  ),
          ),
        );
      },
    );
  }
}
