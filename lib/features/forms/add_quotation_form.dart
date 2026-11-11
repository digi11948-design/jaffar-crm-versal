import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'form_kit.dart';

/// Opens the Create Quotation popup. Returns true when a quotation was saved.
Future<bool?> showAddQuotationForm(BuildContext context) =>
    showDialog<bool>(context: context, builder: (_) => const _AddQuotationForm());

/// One service line of the quotation.
class _Item {
  _Item()
      : desc = TextEditingController(),
        qty = TextEditingController(text: '1'),
        price = TextEditingController();

  int service = 0; // index in kServiceChoices
  final TextEditingController desc;
  final TextEditingController qty;
  final TextEditingController price;

  double get q => double.tryParse(qty.text.trim()) ?? 0;
  double get p => double.tryParse(price.text.trim().replaceAll(',', '')) ?? 0;
  double get total => (q * p * 100).round() / 100;

  void dispose() {
    desc.dispose();
    qty.dispose();
    price.dispose();
  }
}

String _money(double v) {
  final fixed = v.toStringAsFixed(2);
  final parts = fixed.split('.');
  final whole = parts[0];
  final buf = StringBuffer();
  for (var i = 0; i < whole.length; i++) {
    if (i > 0 && (whole.length - i) % 3 == 0) buf.write(',');
    buf.write(whole[i]);
  }
  return parts[1] == '00' ? buf.toString() : '${buf.toString()}.${parts[1]}';
}

String _isoDate(DateTime d) =>
    '${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

class _AddQuotationForm extends StatefulWidget {
  const _AddQuotationForm();

  @override
  State<_AddQuotationForm> createState() => _AddQuotationFormState();
}

class _AddQuotationFormState extends State<_AddQuotationForm> {
  static const _currencies = {
    'PKR': 'PKR (Rs.)',
    'USD': 'USD (\$)',
    'AED': 'AED',
    'SAR': 'SAR',
  };
  static const _discountTypes = {
    'none': 'No discount',
    'percent': 'Percent (%)',
    'fixed': 'Fixed amount',
  };

  final _form = GlobalKey<FormState>();
  final _client = TextEditingController();
  final _phone = TextEditingController();
  final _company = TextEditingController();
  final _title = TextEditingController();
  final _discount = TextEditingController();
  final _tax = TextEditingController();
  final _terms = TextEditingController();
  final _notes = TextEditingController();

  final List<_Item> _items = [_Item()];
  Map<String, dynamic>? _lead;
  String _currency = 'PKR';
  String _discType = 'none';
  DateTime? _validUntil = DateTime.now().add(const Duration(days: 15));
  bool _saving = false;
  String? _error;

  @override
  void dispose() {
    for (final c in [_client, _phone, _company, _title, _discount, _tax, _terms, _notes]) {
      c.dispose();
    }
    for (final i in _items) {
      i.dispose();
    }
    super.dispose();
  }

  // Same maths as the database trigger, so the numbers on screen match.
  ({double sub, double disc, double tax, double total}) _calc() {
    final sub = _items.fold<double>(0, (a, i) => a + i.total);
    final dv = double.tryParse(_discount.text.trim().replaceAll(',', '')) ?? 0;
    double disc = 0;
    if (_discType == 'percent') {
      disc = (sub * dv / 100 * 100).round() / 100;
    } else if (_discType == 'fixed') {
      disc = dv < sub ? dv : sub;
    }
    final rate = double.tryParse(_tax.text.trim()) ?? 0;
    final tax = ((sub - disc) * rate / 100 * 100).round() / 100;
    return (sub: sub, disc: disc, tax: tax, total: sub - disc + tax);
  }

  Future<void> _save() async {
    if (_saving) return;
    if (!(_form.currentState?.validate() ?? false)) return;

    if (_lead == null) {
      setState(() => _error =
      'Pick the client from your leads: type the name and tap the result in the list.');
      return;
    }
    for (var n = 0; n < _items.length; n++) {
      final it = _items[n];
      if (it.desc.text.trim().isEmpty) {
        setState(() => _error = 'Service ${n + 1}: write the description.');
        return;
      }
      if (it.q <= 0) {
        setState(() => _error = 'Service ${n + 1}: quantity must be more than 0.');
        return;
      }
      if (it.price.text.trim().isEmpty || it.p < 0) {
        setState(() => _error = 'Service ${n + 1}: enter the unit price.');
        return;
      }
    }
    final dv = double.tryParse(_discount.text.trim().replaceAll(',', '')) ?? 0;
    if (_discType == 'percent' && dv > 100) {
      setState(() => _error = 'Discount percent cannot be more than 100.');
      return;
    }
    final rate = double.tryParse(_tax.text.trim()) ?? 0;
    if (rate < 0 || rate > 100) {
      setState(() => _error = 'Tax must be between 0 and 100.');
      return;
    }

    setState(() {
      _saving = true;
      _error = null;
    });
    final db = Supabase.instance.client;
    final uid = db.auth.currentUser!.id;
    String? quoteId;
    try {
      final title = _title.text.trim().isEmpty
          ? 'Quotation for ${_lead!['business_name']}'
          : _title.text.trim();
      final terms = _terms.text.trim();
      final notes = _notes.text.trim();

      // The database only accepts a new quotation as a Draft with subtotal 0.
      // The subtotal and total are worked out by the database from the items.
      final q = await db
          .from('quotations')
          .insert({
        'lead_id': _lead!['id'],
        'agent_id': uid,
        'created_by': uid,
        'title': title,
        'status': 'draft',
        'currency': _currency,
        'subtotal': 0,
        'discount_type': _discType,
        'discount_value': _discType == 'none' ? 0 : dv,
        'tax_rate': rate,
        'payment_terms': terms.isEmpty ? null : terms,
        'valid_until': _validUntil == null ? null : _isoDate(_validUntil!),
        'notes': notes.isEmpty ? null : notes,
      })
          .select('id')
          .single();
      quoteId = q['id'].toString();

      await db.from('quotation_items').insert([
        for (var n = 0; n < _items.length; n++)
          {
            'quotation_id': quoteId,
            'service_code': kServiceChoices[_items[n].service].code,
            'description': _items[n].desc.text.trim(),
            'is_custom': kServiceChoices[_items[n].service].code == null,
            'quantity': _items[n].q,
            'unit_price': _items[n].p,
            'sort_order': n,
          },
      ]);

      // Read it back so the agent sees the total the database calculated.
      String message = 'Quotation saved as Draft.';
      try {
        final saved = await db
            .from('quotations')
            .select('quotation_code,total,currency')
            .eq('id', quoteId)
            .single();
        final code = (saved['quotation_code'] ?? '').toString();
        final total = double.tryParse('${saved['total']}') ?? 0;
        message = 'Quotation ${code.isEmpty ? '' : '$code '}saved as Draft. '
            'Total: ${saved['currency']} ${_money(total)}';
      } catch (_) {}

      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(message)));
        Navigator.pop(context, true);
      }
    } on PostgrestException catch (e) {
      // Do not leave an empty draft behind if the items failed.
      if (quoteId != null) {
        try {
          await db.from('quotations').delete().eq('id', quoteId);
        } catch (_) {}
      }
      if (mounted) setState(() => _error = e.message);
    } catch (e) {
      if (mounted) setState(() => _error = e.toString());
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Widget _itemCard(BuildContext context, int n) {
    final theme = Theme.of(context);
    final it = _items[n];
    return Container(
      key: ObjectKey(it),
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.fromLTRB(12, 10, 12, 12),
      decoration: BoxDecoration(
        border: Border.all(color: theme.dividerColor),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          Text('Service ${n + 1}',
              style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w800)),
          const Spacer(),
          if (_items.length > 1)
            IconButton(
              tooltip: 'Remove',
              visualDensity: VisualDensity.compact,
              icon: const Icon(Icons.delete_outline, size: 20),
              onPressed: _saving
                  ? null
                  : () {
                final gone = _items[n];
                setState(() => _items.removeAt(n));
                // Dispose after the row has left the screen.
                WidgetsBinding.instance
                    .addPostFrameCallback((_) => gone.dispose());
              },
            ),
        ]),
        labeled(
          context,
          'Service',
          FDrop<int>(
            value: it.service,
            items: {
              for (var i = 0; i < kServiceChoices.length; i++)
                i: kServiceChoices[i].label,
            },
            onChanged: (v) => setState(() => it.service = v),
          ),
        ),
        labeled(
          context,
          'Description *',
          FText(
              controller: it.desc,
              lines: 2,
              hint: 'What is included in this service'),
        ),
        Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Expanded(
            child: labeled(
              context,
              'Quantity',
              FText(
                controller: it.qty,
                keyboard: const TextInputType.numberWithOptions(decimal: true),
                onChanged: (_) => setState(() {}),
              ),
              last: true,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            flex: 2,
            child: labeled(
              context,
              'Unit price *',
              FText(
                controller: it.price,
                keyboard: const TextInputType.numberWithOptions(decimal: true),
                onChanged: (_) => setState(() {}),
              ),
              last: true,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            flex: 2,
            child: labeled(
              context,
              'Line total',
              Container(
                height: 44,
                alignment: Alignment.centerLeft,
                child: Text('$_currency ${_money(it.total)}',
                    style: const TextStyle(
                        fontSize: 14, fontWeight: FontWeight.w800)),
              ),
              last: true,
            ),
          ),
        ]),
      ]),
    );
  }

  Widget _totalRow(String k, String v, {bool bold = false}) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 3),
    child: Row(children: [
      Text(k,
          style: TextStyle(
              fontSize: bold ? 14 : 12.5,
              fontWeight: bold ? FontWeight.w800 : FontWeight.w500)),
      const Spacer(),
      Text(v,
          style: TextStyle(
              fontSize: bold ? 15 : 12.5,
              fontWeight: bold ? FontWeight.w800 : FontWeight.w700)),
    ]),
  );

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final c = _calc();
    return Form(
      key: _form,
      child: FormShell(
        title: 'Create Quotation',
        saveLabel: 'Save Draft',
        saving: _saving,
        error: _error,
        onSave: _save,
        maxWidth: 500,
        children: [
          twoCols(
            labeled(
              context,
              'Client / Lead *',
              LeadPicker(
                controller: _client,
                hint: 'Type a name, pick a lead',
                onPicked: (l) => setState(() {
                  _lead = l;
                  if (l != null) {
                    if (_phone.text.trim().isEmpty) {
                      _phone.text = (l['phone'] ?? '').toString();
                    }
                    _company.text = (l['business_name'] ?? '').toString();
                    if (_title.text.trim().isEmpty) {
                      _title.text = 'Quotation for ${l['business_name']}';
                    }
                  }
                }),
                validator: (v) => (v == null || v.trim().isEmpty)
                    ? 'Client is required'
                    : null,
              ),
            ),
            labeled(context, 'Contact number',
                FText(controller: _phone, keyboard: TextInputType.phone)),
          ),
          twoCols(
            labeled(context, 'Company', FText(controller: _company)),
            labeled(
              context,
              'Quotation title',
              FText(controller: _title, hint: 'e.g. Website + SEO package'),
            ),
          ),
          twoCols(
            labeled(
              context,
              'Currency',
              FDrop<String>(
                value: _currency,
                items: _currencies,
                onChanged: (v) => setState(() => _currency = v),
              ),
            ),
            labeled(
              context,
              'Valid until',
              DateBox(
                value: _validUntil,
                allowPast: false,
                onChanged: (d) => setState(() => _validUntil = d),
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.only(top: 4, bottom: 10),
            child: Row(children: [
              const Text('Services',
                  style: TextStyle(fontSize: 14, fontWeight: FontWeight.w800)),
              const Spacer(),
              TextButton.icon(
                onPressed: _saving
                    ? null
                    : () => setState(() => _items.add(_Item())),
                icon: const Icon(Icons.add, size: 18),
                label: const Text('Add service'),
              ),
            ]),
          ),
          for (var n = 0; n < _items.length; n++) _itemCard(context, n),
          twoCols(
            labeled(
              context,
              'Discount',
              FDrop<String>(
                value: _discType,
                items: _discountTypes,
                onChanged: (v) => setState(() {
                  _discType = v;
                  if (v == 'none') _discount.clear();
                }),
              ),
            ),
            labeled(
              context,
              _discType == 'percent' ? 'Discount (%)' : 'Discount amount',
              Opacity(
                opacity: _discType == 'none' ? 0.45 : 1,
                child: IgnorePointer(
                  ignoring: _discType == 'none',
                  child: FText(
                    controller: _discount,
                    keyboard:
                    const TextInputType.numberWithOptions(decimal: true),
                    onChanged: (_) => setState(() {}),
                  ),
                ),
              ),
            ),
          ),
          labeled(
            context,
            'Tax (%) if applicable',
            Align(
              alignment: Alignment.centerLeft,
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 200),
                child: FText(
                  controller: _tax,
                  hint: '0',
                  keyboard:
                  const TextInputType.numberWithOptions(decimal: true),
                  onChanged: (_) => setState(() {}),
                ),
              ),
            ),
          ),
          Container(
            margin: const EdgeInsets.only(bottom: 14),
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: theme.colorScheme.primary.withValues(alpha: 0.07),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Column(children: [
              _totalRow('Subtotal', '$_currency ${_money(c.sub)}'),
              if (c.disc > 0)
                _totalRow('Discount', '- $_currency ${_money(c.disc)}'),
              if (c.tax > 0) _totalRow('Tax', '$_currency ${_money(c.tax)}'),
              const Divider(height: 14),
              _totalRow('Total amount', '$_currency ${_money(c.total)}',
                  bold: true),
            ]),
          ),
          labeled(
            context,
            'Payment terms',
            FText(
                controller: _terms,
                lines: 2,
                hint: 'e.g. 50% advance, 50% on delivery'),
          ),
          labeled(context, 'Additional notes',
              FText(controller: _notes, lines: 3),
              last: true),
          const SizedBox(height: 8),
        ],
      ),
    );
  }
}