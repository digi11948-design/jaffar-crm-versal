import 'package:flutter/material.dart';

import '../../features/leads/add_lead_form.dart';
import '../../features/meetings/add_meeting_form.dart';
import '../../features/followups/add_followup_form.dart';
import '../../features/quotations/add_quotation_form.dart';


/// Round "+" button (bottom right). Tap it and a small box opens above it
/// with: Add Lead, Add Meeting, Add Follow-up, Create Quotation.
/// [onSaved] runs after any form was saved, so the page behind can refresh.
class QuickAddMenu extends StatelessWidget {
  const QuickAddMenu({super.key, this.onSaved});

  final VoidCallback? onSaved;

  static const double _itemH = 38;
  static const double _menuW = 176;

  Future<void> _showMenu(BuildContext context) async {
    final box = context.findRenderObject() as RenderBox;
    final overlay =
    Overlay.of(context).context.findRenderObject() as RenderBox;
    final topLeft = box.localToGlobal(Offset.zero, ancestor: overlay);
    final bottomRight =
    box.localToGlobal(box.size.bottomRight(Offset.zero), ancestor: overlay);

    // Open above the button, right edges lined up.
    const menuH = _itemH * 4 + 16;
    final left = bottomRight.dx - _menuW;
    final top = topLeft.dy - menuH - 8;

    final choice = await showMenu<int>(
      context: context,
      position: RelativeRect.fromLTRB(
        left,
        top,
        overlay.size.width - bottomRight.dx,
        overlay.size.height - topLeft.dy + 8,
      ),
      constraints: const BoxConstraints.tightFor(width: _menuW),
      elevation: 8,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      items: [
        _item(0, Icons.person_add_alt_1, 'Add Lead'),
        _item(1, Icons.event_available_outlined, 'Add Meeting'),
        _item(2, Icons.alarm_add_outlined, 'Add Follow-up'),
        _item(3, Icons.description_outlined, 'Create Quotation'),
      ],
    );
    if (choice == null || !context.mounted) return;

    bool? saved;
    switch (choice) {
      case 0:
        saved = await showAddLeadForm(context);
      case 1:
        saved = await showAddMeetingForm(context);
      case 2:
        saved = await showAddFollowupForm(context);
      case 3:
        saved = await showAddQuotationForm(context);
    }
    if (saved == true) onSaved?.call();
  }

  PopupMenuItem<int> _item(int value, IconData icon, String label) =>
      PopupMenuItem<int>(
        value: value,
        height: _itemH,
        padding: const EdgeInsets.symmetric(horizontal: 14),
        child: Row(children: [
          Icon(icon, size: 17),
          const SizedBox(width: 10),
          Expanded(
            child: Text(label,
                overflow: TextOverflow.ellipsis,
                style:
                const TextStyle(fontSize: 13, fontWeight: FontWeight.w600)),
          ),
        ]),
      );

  @override
  Widget build(BuildContext context) => FloatingActionButton(
    tooltip: 'Add new',
    onPressed: () => _showMenu(context),
    child: const Icon(Icons.add, size: 28),
  );
}
