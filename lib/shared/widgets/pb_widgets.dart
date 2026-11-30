import 'package:flutter/material.dart';
import '../theme/pb_theme.dart';

class PbPrimaryButton extends StatelessWidget {
  const PbPrimaryButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.loading = false,
    this.icon,
    this.color,
  });
  final String label;
  final VoidCallback? onPressed;
  final bool loading;
  final IconData? icon;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final enabled = onPressed != null && !loading;
    final base = color ?? PbColors.rose;
    return SizedBox(
      height: 56,
      width: double.infinity,
      child: DecoratedBox(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(24),
          boxShadow: enabled
              ? [BoxShadow(color: base.withOpacity(0.2), offset: const Offset(0, 6), blurRadius: 12)]
              : null,
        ),
        child: FilledButton(
          onPressed: enabled ? onPressed : null,
          style: FilledButton.styleFrom(
            backgroundColor: base,
            disabledBackgroundColor: base.withOpacity(0.35),
            foregroundColor: Colors.white,
            disabledForegroundColor: Colors.white,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
            textStyle: PbText.button,
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              if (loading)
                const SizedBox(
                  width: 20,
                  height: 20,
                  child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                )
              else if (icon != null)
                Icon(icon, size: 20),
              if (loading || icon != null) const SizedBox(width: 8),
              Flexible(child: Text(label, overflow: TextOverflow.ellipsis)),
            ],
          ),
        ),
      ),
    );
  }
}

class PbSecondaryButton extends StatelessWidget {
  const PbSecondaryButton({super.key, required this.label, required this.onPressed, this.color});
  final String label;
  final VoidCallback? onPressed;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final c = color ?? PbColors.rose;
    return SizedBox(
      height: 56,
      width: double.infinity,
      child: OutlinedButton(
        onPressed: onPressed,
        style: OutlinedButton.styleFrom(
          foregroundColor: c,
          side: BorderSide(color: c),
          shape: const StadiumBorder(),
          textStyle: PbText.button,
        ),
        child: Text(label),
      ),
    );
  }
}

class PbCard extends StatelessWidget {
  const PbCard({super.key, required this.child, this.padding = const EdgeInsets.all(20), this.color, this.onTap});
  final Widget child;
  final EdgeInsets padding;
  final Color? color;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: color ?? PbColors.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(24),
        side: const BorderSide(color: PbColors.border),
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(24),
        onTap: onTap,
        child: Padding(padding: padding, child: child),
      ),
    );
  }
}

enum PbChipKind { done, upcoming, pending }

class PbStatusChip extends StatelessWidget {
  const PbStatusChip({super.key, required this.label, required this.kind});
  final String label;
  final PbChipKind kind;

  @override
  Widget build(BuildContext context) {
    Color bg;
    Color fg;
    BoxBorder? border;
    switch (kind) {
      case PbChipKind.done:
        bg = PbColors.blueTint;
        fg = PbColors.blueDeep;
      case PbChipKind.upcoming:
        bg = PbColors.roseTint;
        fg = PbColors.roseDeep;
      case PbChipKind.pending:
        bg = Colors.white;
        fg = PbColors.roseDeep;
        border = Border.all(color: PbColors.border);
    }
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
      decoration: BoxDecoration(color: bg, borderRadius: BorderRadius.circular(999), border: border),
      child: Text(label, style: PbText.chip.copyWith(color: fg)),
    );
  }
}

class PbPageHeader extends StatelessWidget {
  const PbPageHeader({super.key, required this.title, this.onBack, this.blue = false, this.showBack = true});
  final String title;
  final VoidCallback? onBack;
  final bool blue;
  final bool showBack;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: 6, bottom: 8),
      child: Row(
        children: [
          if (showBack)
            Semantics(
              button: true,
              label: 'Kembali',
              child: InkWell(
                customBorder: const CircleBorder(),
                onTap: onBack ?? () => Navigator.of(context).maybePop(),
                child: SizedBox(
                  width: 48,
                  height: 48,
                  child: Center(
                    child: Container(
                      width: 40,
                      height: 40,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: blue ? PbColors.blue : PbColors.roseTint,
                      ),
                      child: Icon(Icons.arrow_back, size: 20, color: blue ? Colors.white : PbColors.rose),
                    ),
                  ),
                ),
              ),
            ),
          if (showBack) const SizedBox(width: 8),
          Expanded(child: Text(title, style: PbText.title, maxLines: 2)),
        ],
      ),
    );
  }
}

class PbDisclaimer extends StatelessWidget {
  const PbDisclaimer({super.key});
  @override
  Widget build(BuildContext context) => const Padding(
        padding: EdgeInsets.symmetric(vertical: 8),
        child: Text(
          '• Informasi ini bukan pengganti bidan/dokter',
          textAlign: TextAlign.center,
          style: PbText.disclaimer,
        ),
      );
}

class PbNavItem {
  const PbNavItem(this.icon, this.label);
  final IconData icon;
  final String label;
}

class PbBottomNav extends StatelessWidget {
  const PbBottomNav({super.key, required this.items, required this.index, required this.onTap, this.blue = false});
  final List<PbNavItem> items;
  final int index;
  final ValueChanged<int> onTap;
  final bool blue;

  @override
  Widget build(BuildContext context) {
    final activeBg = blue ? PbColors.blueTint : PbColors.roseTint;
    final activeFg = blue ? PbColors.blue : PbColors.rose;
    return Container(
      height: 76,
      margin: const EdgeInsets.fromLTRB(20, 0, 20, 8),
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: PbColors.border),
        boxShadow: [BoxShadow(color: PbColors.ink.withOpacity(0.06), offset: const Offset(0, 3), blurRadius: 8)],
      ),
      child: Row(
        children: [
          for (var i = 0; i < items.length; i++)
            Expanded(
              child: Semantics(
                button: true,
                selected: i == index,
                label: items[i].label,
                child: InkWell(
                  customBorder: const StadiumBorder(),
                  onTap: () => onTap(i),
                  child: Container(
                    decoration: BoxDecoration(
                      color: i == index ? activeBg : Colors.transparent,
                      borderRadius: BorderRadius.circular(999),
                    ),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(items[i].icon, size: 21, color: i == index ? activeFg : PbColors.secondary),
                        const SizedBox(height: 3),
                        Text(
                          items[i].label,
                          style: TextStyle(
                            fontFamily: 'Figtree',
                            fontSize: 11,
                            fontWeight: i == index ? FontWeight.w700 : FontWeight.w400,
                            color: i == index ? activeFg : PbColors.secondary,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class PbChecklistItem extends StatelessWidget {
  const PbChecklistItem({
    super.key,
    required this.label,
    required this.checked,
    required this.onTap,
    this.icon,
    this.blue = false,
  });
  final String label;
  final bool checked;
  final VoidCallback onTap;
  final IconData? icon;
  final bool blue;

  @override
  Widget build(BuildContext context) {
    final accent = blue ? PbColors.blue : PbColors.rose;
    final doneBg = blue ? PbColors.blueTint : PbColors.roseTint;
    return Semantics(
      checked: checked,
      label: label,
      child: Material(
        color: checked ? doneBg : Colors.white,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(24),
          side: BorderSide(color: checked ? Colors.transparent : PbColors.border),
        ),
        child: InkWell(
          borderRadius: BorderRadius.circular(24),
          onTap: onTap,
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 60),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              child: Row(
                children: [
                  Container(
                    width: 28,
                    height: 28,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: checked ? accent : Colors.white,
                      border: Border.all(color: checked ? accent : PbColors.border, width: 1.5),
                    ),
                    child: checked ? const Icon(Icons.check, size: 17, color: Colors.white) : null,
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      label,
                      style: PbText.body.copyWith(
                        color: checked ? PbColors.secondary : PbColors.ink,
                        decoration: checked ? TextDecoration.lineThrough : null,
                      ),
                    ),
                  ),
                  if (icon != null) Icon(icon, size: 19, color: PbColors.secondary),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class PbMedicalAlert extends StatelessWidget {
  const PbMedicalAlert({super.key, required this.title, required this.text, this.blue = false});
  final String title;
  final String text;
  final bool blue;

  @override
  Widget build(BuildContext context) {
    final accent = blue ? PbColors.blue : PbColors.rose;
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: blue ? PbColors.blueTint : PbColors.roseTint,
        borderRadius: BorderRadius.circular(24),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 36,
            height: 36,
            decoration: BoxDecoration(shape: BoxShape.circle, color: accent),
            child: const Icon(Icons.warning_amber_rounded, size: 20, color: Colors.white),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: PbText.bodyBold.copyWith(color: blue ? PbColors.blue : PbColors.roseDeep)),
                const SizedBox(height: 4),
                Text(text, style: PbText.bodySecondary),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class PbOfflineBanner extends StatelessWidget {
  const PbOfflineBanner({super.key});
  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: PbColors.roseTint,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: PbColors.border),
      ),
      child: const Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Tidak ada koneksi. Data disimpan di perangkat dan dikirim saat online', style: PbText.body),
          SizedBox(height: 12),
          PbStatusChip(label: 'Menunggu sinkron', kind: PbChipKind.pending),
        ],
      ),
    );
  }
}

class PbTextField extends StatelessWidget {
  const PbTextField({
    super.key,
    required this.label,
    this.controller,
    this.hint,
    this.obscure = false,
    this.errorText,
    this.onChanged,
    this.keyboardType,
    this.suffix,
    this.maxLength,
    this.prefix,
    this.readOnly = false,
    this.onTap,
    this.maxLines = 1,
  });
  final String label;
  final TextEditingController? controller;
  final String? hint;
  final bool obscure;
  final String? errorText;
  final ValueChanged<String>? onChanged;
  final TextInputType? keyboardType;
  final Widget? suffix;
  final Widget? prefix;
  final int? maxLength;
  final bool readOnly;
  final VoidCallback? onTap;
  final int maxLines;

  @override
  Widget build(BuildContext context) {
    final hasError = errorText != null;
    OutlineInputBorder b(Color c, [double w = 1]) => OutlineInputBorder(
          borderRadius: BorderRadius.circular(24),
          borderSide: BorderSide(color: c, width: w),
        );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: PbText.bodyBold),
        const SizedBox(height: 8),
        TextField(
          controller: controller,
          obscureText: obscure,
          onChanged: onChanged,
          keyboardType: keyboardType,
          maxLength: maxLength,
          maxLines: maxLines,
          readOnly: readOnly,
          onTap: onTap,
          style: PbText.body,
          decoration: InputDecoration(
            hintText: hint,
            hintStyle: PbText.bodySecondary,
            filled: true,
            fillColor: Colors.white,
            counterText: '',
            prefixIcon: prefix,
            suffixIcon: suffix,
            contentPadding: EdgeInsets.symmetric(horizontal: 20, vertical: maxLines > 1 ? 18 : 17),
            constraints: maxLines > 1 ? null : const BoxConstraints(minHeight: 56),
            enabledBorder: b(hasError ? PbColors.roseDeep : PbColors.border),
            focusedBorder: b(hasError ? PbColors.roseDeep : PbColors.rose, 1.5),
          ),
        ),
        if (hasError)
          Padding(
            padding: const EdgeInsets.only(top: 6, left: 4),
            child: Text(errorText!, style: PbText.caption.copyWith(color: PbColors.roseDeep)),
          ),
      ],
    );
  }
}

class PbSwitch extends StatelessWidget {
  const PbSwitch({super.key, required this.value, required this.onChanged, this.label});
  final bool value;
  final ValueChanged<bool> onChanged;
  final String? label;
  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: label,
      child: Switch(
        value: value,
        onChanged: onChanged,
        activeTrackColor: PbColors.rose,
        activeColor: Colors.white,
        inactiveTrackColor: PbColors.border,
        inactiveThumbColor: Colors.white,
        trackOutlineColor: WidgetStateProperty.all(Colors.transparent),
      ),
    );
  }
}

class PbAvatar extends StatelessWidget {
  const PbAvatar({super.key, required this.initial, this.blue = false, this.size = 48, this.onTap});
  final String initial;
  final bool blue;
  final double size;
  final VoidCallback? onTap;
  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: onTap != null,
      label: 'Profil',
      child: InkWell(
        customBorder: const CircleBorder(),
        onTap: onTap,
        child: Container(
          width: size,
          height: size,
          alignment: Alignment.center,
          decoration: BoxDecoration(shape: BoxShape.circle, color: blue ? PbColors.blueTint : PbColors.roseTint),
          child: Text(
            initial,
            style: PbText.h2.copyWith(color: blue ? PbColors.blue : PbColors.rose, fontSize: size * 0.34),
          ),
        ),
      ),
    );
  }
}
