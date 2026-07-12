import 'package:flutter/material.dart';

import '/core/extensions/context_extensions.dart';
import '../../domain/entities/device_contact.dart';

/// One selectable row in the import list: avatar (initials), name/phone, and a
/// trailing checkbox. Tapping anywhere toggles selection.
class DeviceContactTile extends StatelessWidget {
  const DeviceContactTile({
    super.key,
    required this.contact,
    required this.selected,
    this.onTap,
  });

  final DeviceContact contact;
  final bool selected;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return ListTile(
      onTap: onTap,
      contentPadding: const EdgeInsetsDirectional.symmetric(horizontal: 16, vertical: 2),
      leading: CircleAvatar(
        radius: 20,
        backgroundColor: context.colors.primary.withValues(alpha: 0.14),
        child: Text(
          _initials(contact.name),
          style: context.text.titleSmall?.copyWith(color: context.colors.primary),
        ),
      ),
      title: Text(contact.name, maxLines: 1, overflow: TextOverflow.ellipsis),
      subtitle: contact.phone != null ? Text(contact.phone!) : null,
      trailing: Checkbox(
        value: selected,
        onChanged: onTap == null ? null : (_) => onTap!.call(),
      ),
    );
  }

  static String _initials(String name) {
    final parts = name.trim().split(RegExp(r'\s+'));
    if (parts.isEmpty || parts.first.isEmpty) return '؟';
    if (parts.length == 1) return parts.first.characters.take(2).toString().toUpperCase();
    return (parts.first.characters.first + parts.last.characters.first).toUpperCase();
  }
}
