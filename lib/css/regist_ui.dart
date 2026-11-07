import 'package:flutter/material.dart';

abstract final class RegistColors {
  static const Color deepPurple = Color(0xFF40205F);
  static const Color purple = Color(0xFF7B3FC6);
  static const Color rose = Color(0xFFD74472);
  static const Color background = Color(0xFFFBF8FE);
  static const Color lightPurple = Color(0xFFF0E8FA);
  static const Color border = Color(0xFFE5DCEC);
}

class RegistEntrance extends StatelessWidget {
  const RegistEntrance({required this.child, super.key});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: 1),
      duration: const Duration(milliseconds: 650),
      curve: Curves.easeOutCubic,
      child: child,
      builder: (context, progress, child) {
        return Opacity(
          opacity: progress,
          child: Transform.translate(
            offset: Offset(0, 18 * (1 - progress)),
            child: child,
          ),
        );
      },
    );
  }
}

abstract final class RegistInputDecoration {
  static InputDecoration build({
    required String label,
    required String hint,
    required IconData icon,
  }) {
    return InputDecoration(
      labelText: label,
      hintText: hint,
      prefixIcon: Icon(icon, color: RegistColors.purple),
      filled: true,
      fillColor: Colors.white,
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(13),
        borderSide: const BorderSide(color: RegistColors.border),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(13),
        borderSide: const BorderSide(color: RegistColors.border),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(13),
        borderSide: const BorderSide(color: RegistColors.purple, width: 1.5),
      ),
      errorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(13),
        borderSide: const BorderSide(color: Colors.redAccent),
      ),
      focusedErrorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(13),
        borderSide: const BorderSide(color: Colors.redAccent, width: 1.5),
      ),
    );
  }
}

class RegistFormField extends StatelessWidget {
  const RegistFormField({
    required this.controller,
    required this.label,
    required this.hint,
    required this.icon,
    required this.validator,
    this.keyboardType,
    this.textCapitalization = TextCapitalization.none,
    this.maxLines = 1,
    super.key,
  });

  final TextEditingController controller;
  final String label;
  final String hint;
  final IconData icon;
  final String? Function(String?) validator;
  final TextInputType? keyboardType;
  final TextCapitalization textCapitalization;
  final int maxLines;

  @override
  Widget build(BuildContext context) {
    return TextFormField(
      controller: controller,
      decoration: RegistInputDecoration.build(
        label: label,
        hint: hint,
        icon: icon,
      ),
      validator: validator,
      keyboardType: keyboardType,
      textCapitalization: textCapitalization,
      maxLines: maxLines,
    );
  }
}

class RegistPageHeading extends StatelessWidget {
  const RegistPageHeading({
    required this.title,
    required this.subtitle,
    super.key,
  });

  final String title;
  final String subtitle;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(22),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [RegistColors.deepPurple, RegistColors.rose],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: RegistColors.deepPurple.withValues(alpha: 0.18),
            blurRadius: 18,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Row(
        children: [
          const CircleAvatar(
            radius: 26,
            backgroundColor: Colors.white24,
            child: Icon(Icons.assignment_ind_outlined, color: Colors.white),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(
                    color: Colors.white,
                    fontFamily: 'serif',
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  subtitle,
                  style: const TextStyle(
                    color: Colors.white70,
                    height: 1.45,
                    fontSize: 13,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class RegistSectionHeading extends StatelessWidget {
  const RegistSectionHeading({
    required this.number,
    required this.title,
    required this.subtitle,
    super.key,
  });

  final String number;
  final String title;
  final String subtitle;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Container(
          width: 42,
          height: 42,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: RegistColors.lightPurple,
            borderRadius: BorderRadius.circular(13),
          ),
          child: Text(
            number,
            style: const TextStyle(
              color: RegistColors.deepPurple,
              fontWeight: FontWeight.bold,
            ),
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: const TextStyle(
                  color: RegistColors.deepPurple,
                  fontFamily: 'serif',
                  fontSize: 17,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 3),
              Text(
                subtitle,
                style: const TextStyle(color: Colors.black54, fontSize: 12),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class RegistSelectionCounter extends StatelessWidget {
  const RegistSelectionCounter({required this.selected, super.key});

  final int selected;

  @override
  Widget build(BuildContext context) {
    final isValid = selected >= 3 && selected <= 4;
    return AnimatedContainer(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        color: isValid ? const Color(0xFFE8F7F1) : RegistColors.lightPurple,
        borderRadius: BorderRadius.circular(12),
      ),
      duration: const Duration(milliseconds: 220),
      curve: Curves.easeOut,
      child: Row(
        children: [
          Icon(
            isValid ? Icons.check_circle_outline : Icons.info_outline,
            color: isValid ? const Color(0xFF27845D) : RegistColors.purple,
            size: 19,
          ),
          const SizedBox(width: 9),
          Text(
            '$selected dari 4 mata kuliah dipilih',
            style: TextStyle(
              color: isValid
                  ? const Color(0xFF216B4D)
                  : RegistColors.deepPurple,
              fontWeight: FontWeight.w600,
              fontSize: 13,
            ),
          ),
        ],
      ),
    );
  }
}

class RegistSelectableCourseCard extends StatelessWidget {
  const RegistSelectableCourseCard({
    required this.course,
    required this.selected,
    required this.onChanged,
    super.key,
  });

  final Map<String, String> course;
  final bool selected;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    return AnimatedContainer(
      margin: const EdgeInsets.only(bottom: 10),
      duration: const Duration(milliseconds: 220),
      curve: Curves.easeOutCubic,
      decoration: BoxDecoration(
        color: selected ? const Color(0xFFFFF1F5) : Colors.white,
        borderRadius: BorderRadius.circular(15),
        border: Border.all(
          color: selected ? RegistColors.rose : RegistColors.border,
          width: selected ? 1.4 : 1,
        ),
        boxShadow: selected
            ? [
                BoxShadow(
                  color: RegistColors.rose.withValues(alpha: 0.08),
                  blurRadius: 12,
                  offset: const Offset(0, 4),
                ),
              ]
            : const [],
      ),
      child: CheckboxListTile(
        value: selected,
        onChanged: (value) => onChanged(value ?? false),
        activeColor: RegistColors.rose,
        controlAffinity: ListTileControlAffinity.leading,
        contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
        title: Text(
          course['name']!,
          style: const TextStyle(
            color: RegistColors.deepPurple,
            fontSize: 14,
            fontWeight: FontWeight.w700,
          ),
        ),
        subtitle: Padding(
          padding: const EdgeInsets.only(top: 5),
          child: Text(
            '${course['code']} • ${course['credits']} • ${course['time']}',
            style: const TextStyle(color: Colors.black54, height: 1.4),
          ),
        ),
      ),
    );
  }
}

class RegistNotice extends StatelessWidget {
  const RegistNotice(this.message, {super.key});

  final String message;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: const Color(0xFFF5EEFC),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFE6D9F3)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Icon(Icons.info_outline_rounded, color: RegistColors.purple),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              message,
              style: const TextStyle(
                color: RegistColors.deepPurple,
                height: 1.4,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
