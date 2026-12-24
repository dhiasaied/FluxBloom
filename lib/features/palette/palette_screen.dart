import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../../core/theme/flux_palette.dart';
import '../../core/theme/flux_theme.dart';
import '../../core/theme/flux_tokens.dart';
import '../../core/theme/palette_controller.dart';
import '../../core/widgets/flux_button.dart';
import '../../core/widgets/flux_page.dart';
import '../game/view/pipe_painter.dart';
import 'color_wheel.dart';

/// Where players mix their own garden. Every change repaints the whole app.
class PaletteScreen extends StatefulWidget {
  const PaletteScreen({super.key});

  static void open(BuildContext context) => unawaited(Navigator.of(context)
      .push(FluxRoute<void>(builder: (_) => const PaletteScreen())));

  @override
  State<PaletteScreen> createState() => _PaletteScreenState();
}

class _PaletteScreenState extends State<PaletteScreen> {
  PaletteRole _role = PaletteRole.water;

  @override
  Widget build(BuildContext context) {
    final t = FluxTokens.of(context);
    final controller = context.watch<PaletteController>();
    final palette = controller.palette;

    final presets = _Section(
      title: 'Ready-made gardens',
      child: Wrap(
        spacing: 10,
        runSpacing: 10,
        children: [
          for (final preset in FluxPalette.presets)
            _PresetChip(
              preset: preset,
              selected: preset.encode() == palette.encode(),
              onPressed: () => controller.apply(preset),
            ),
        ],
      ),
    );

    final mixer = _Section(
      title: 'Mix your own',
      child: Column(
        children: [
          Row(
            children: [
              for (final role in PaletteRole.values)
                Expanded(
                  child: _RoleSwatch(
                    role: role,
                    color: palette.of(role),
                    selected: role == _role,
                    onPressed: () => setState(() => _role = role),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 10),
          Text(_role.description,
              style: FluxType.style(15, t.inkSoft, weight: 500)),
          const SizedBox(height: 14),
          ColorWheel(
            key: ValueKey(_role),
            color: palette.of(_role),
            onChanged: (color) => controller.setRole(_role, color),
          ),
          const SizedBox(height: 16),
          _HexField(
            key: ValueKey('hex-${_role.name}'),
            role: _role,
            color: palette.of(_role),
            onChanged: (color) => controller.setRole(_role, color),
          ),
        ],
      ),
    );

    final options = Row(
      children: [
        Expanded(
          child: FluxButton(
            label: palette.night ? 'DAY' : 'NIGHT',
            icon: palette.night
                ? Icons.light_mode_rounded
                : Icons.dark_mode_rounded,
            color: t.water,
            height: 52,
            fontSize: 18,
            onPressed: () => controller.setNight(!palette.night),
          ),
        ),
        const SizedBox(width: 14),
        Expanded(
          child: FluxButton(
            label: 'SURPRISE ME',
            icon: Icons.auto_awesome_rounded,
            color: t.sun,
            height: 52,
            fontSize: 18,
            onPressed: controller.shuffle,
          ),
        ),
      ],
    );

    return FluxPage(
      bleed: true,
      child: Column(
        children: [
          FluxHeader(
            title: 'PALETTE',
            trailing: RoundButton(
              icon: Icons.settings_backup_restore_rounded,
              label: 'Reset palette',
              onPressed: controller.reset,
            ),
          ),
          Expanded(
            child: LayoutBuilder(builder: (context, box) {
              final wide = box.maxWidth >= 720;
              const preview = _PalettePreview();
              return SingleChildScrollView(
                padding: EdgeInsets.fromLTRB(
                    16, 8, 16, 24 + MediaQuery.paddingOf(context).bottom),
                child: Center(
                  child: ConstrainedBox(
                    constraints: BoxConstraints(maxWidth: wide ? 900 : 460),
                    child: wide
                        ? Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            spacing: 20,
                            children: [
                              Expanded(
                                child: Column(
                                    spacing: 18,
                                    children: [preview, options, presets]),
                              ),
                              Expanded(child: mixer),
                            ],
                          )
                        : Column(
                            spacing: 18,
                            children: [preview, options, mixer, presets]),
                  ),
                ),
              );
            }),
          ),
        ],
      ),
    );
  }
}

class _Section extends StatelessWidget {
  const _Section({required this.title, required this.child});

  final String title;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final t = FluxTokens.of(context);
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(18, 16, 18, 20),
      decoration: BoxDecoration(
        color: t.panel,
        borderRadius: BorderRadius.circular(28),
        boxShadow: softShadow(t),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Semantics(
            header: true,
            child: Text(title, style: FluxType.style(19, t.ink, weight: 700)),
          ),
          const SizedBox(height: 14),
          Center(child: child),
        ],
      ),
    );
  }
}

/// A small finished garden that shows all five colours together.
class _PalettePreview extends StatelessWidget {
  const _PalettePreview();

  static const List<TileVisual> _tiles = [
    TileVisual(mask: 2, isFlower: true, wet: 1, bloom: 1, inflow: 1),
    TileVisual(mask: 14, isSource: true, wet: 1),
    TileVisual(mask: 12, wet: 1, inflow: 3),
    TileVisual(mask: 4, isFlower: true, hint: 1),
    TileVisual(mask: 4, isFlower: true),
    TileVisual(mask: 3, wet: 1, inflow: 0),
    TileVisual(mask: 9, wet: 1, inflow: 0),
    TileVisual(mask: 9),
  ];

  @override
  Widget build(BuildContext context) {
    final t = FluxTokens.of(context);
    return Semantics(
      label: 'Preview of your garden',
      image: true,
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: t.panel,
          borderRadius: BorderRadius.circular(28),
          boxShadow: softShadow(t),
        ),
        child: AspectRatio(
          aspectRatio: 2,
          child: CustomPaint(
            painter: BoardPainter(
              cols: 4,
              rows: 2,
              tokens: t,
              tiles: (i) => _tiles[i],
              time: () => .4,
            ),
          ),
        ),
      ),
    );
  }
}

class _RoleSwatch extends StatelessWidget {
  const _RoleSwatch({
    required this.role,
    required this.color,
    required this.selected,
    required this.onPressed,
  });

  final PaletteRole role;
  final Color color;
  final bool selected;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final t = FluxTokens.of(context);
    return Pressable(
      label: role.label,
      selected: selected,
      onPressed: onPressed,
      builder: (context, pressed) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 2),
        child: Column(
          children: [
            AnimatedContainer(
              duration: const Duration(milliseconds: 200),
              width: 48,
              height: 48,
              padding: EdgeInsets.all(selected ? 5 : 3),
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                border: Border.all(
                    color: selected ? t.ink : Colors.transparent, width: 3),
              ),
              child: DecoratedBox(
                decoration: BoxDecoration(
                  color: color,
                  shape: BoxShape.circle,
                  border: Border.all(color: t.ink.withValues(alpha: .15)),
                ),
              ),
            ),
            const SizedBox(height: 4),
            FittedBox(
              child: Text(role.label,
                  style: FluxType.style(13, selected ? t.ink : t.inkSoft)),
            ),
          ],
        ),
      ),
    );
  }
}

class _PresetChip extends StatelessWidget {
  const _PresetChip({
    required this.preset,
    required this.selected,
    required this.onPressed,
  });

  final FluxPalette preset;
  final bool selected;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final t = FluxTokens.of(context);
    final own = FluxTokens.from(preset);
    return Pressable(
      label: '${preset.name} palette',
      selected: selected,
      onPressed: onPressed,
      builder: (context, pressed) => Transform.scale(
        scale: 1 - pressed * .04,
        child: Container(
          width: 122,
          padding: const EdgeInsets.fromLTRB(12, 10, 12, 10),
          decoration: BoxDecoration(
            color: own.backdrop,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(
              color: selected ? t.ink : t.ink.withValues(alpha: .12),
              width: selected ? 3 : 1,
              strokeAlign: BorderSide.strokeAlignOutside,
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  for (final role in PaletteRole.values)
                    Expanded(
                      child: Container(
                        height: 18,
                        margin: const EdgeInsets.only(right: 2),
                        decoration: BoxDecoration(
                          color: preset.of(role),
                          borderRadius: BorderRadius.circular(6),
                        ),
                      ),
                    ),
                ],
              ),
              const SizedBox(height: 6),
              Text(preset.name, style: FluxType.style(15, own.ink)),
            ],
          ),
        ),
      ),
    );
  }
}

/// Exact entry for one colour, kept in step with the wheel.
class _HexField extends StatefulWidget {
  const _HexField({
    super.key,
    required this.role,
    required this.color,
    required this.onChanged,
  });

  final PaletteRole role;
  final Color color;
  final ValueChanged<Color> onChanged;

  @override
  State<_HexField> createState() => _HexFieldState();
}

class _HexFieldState extends State<_HexField> {
  late final TextEditingController _text =
      TextEditingController(text: FluxPalette.hexOf(widget.color));
  final FocusNode _focus = FocusNode();

  @override
  void initState() {
    super.initState();
    _focus.addListener(() {
      // Leaving a half-typed code restores the colour in use.
      if (!_focus.hasFocus) _text.text = FluxPalette.hexOf(widget.color);
    });
  }

  @override
  void didUpdateWidget(_HexField oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.color != widget.color &&
        FluxPalette.parseHex(_text.text)?.rgb != widget.color.rgb) {
      _text.text = FluxPalette.hexOf(widget.color);
    }
  }

  @override
  void dispose() {
    _text.dispose();
    _focus.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final t = FluxTokens.of(context);
    return SizedBox(
      width: 190,
      child: TextField(
        controller: _text,
        focusNode: _focus,
        textAlign: TextAlign.center,
        textCapitalization: TextCapitalization.characters,
        autocorrect: false,
        style: FluxType.style(18, t.ink, spacing: 1.5),
        cursorColor: t.ink,
        inputFormatters: [
          FilteringTextInputFormatter.allow(RegExp('[0-9a-fA-F]')),
          LengthLimitingTextInputFormatter(6),
        ],
        decoration: InputDecoration(
          labelText: '${widget.role.label} hex code',
          floatingLabelAlignment: FloatingLabelAlignment.center,
          labelStyle: FluxType.style(15, t.inkSoft, weight: 500),
          floatingLabelStyle: FluxType.style(15, t.ink, weight: 500),
          prefixText: '#',
          prefixStyle: FluxType.style(18, t.inkSoft),
          filled: true,
          fillColor: t.inset,
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(16),
            borderSide: BorderSide(color: t.ink.withValues(alpha: .3)),
          ),
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(16),
            borderSide: BorderSide(color: t.ink, width: 2),
          ),
        ),
        onChanged: (value) {
          final color = FluxPalette.parseHex(value);
          if (color != null) widget.onChanged(color);
        },
      ),
    );
  }
}
