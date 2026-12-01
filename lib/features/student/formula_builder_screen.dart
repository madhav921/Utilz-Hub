import 'dart:convert';

import 'package:flutter/material.dart';

import '../../app/settings_controller.dart';
import '../../core/logic/expression.dart';
import '../../core/logic/student_math.dart';
import '../../core/services/prefs.dart';
import '../../core/widgets/calculator_scaffold.dart';
import 'student_widgets.dart';

class SavedFormula {
  final String id;
  final String name;
  final String expression;
  final String note;

  const SavedFormula({required this.id, required this.name, required this.expression, this.note = ''});

  List<String> get variables => ExpressionEvaluator.variablesIn(expression);

  Map<String, dynamic> toJson() => {'i': id, 'n': name, 'x': expression, 'o': note};

  factory SavedFormula.fromJson(Map<String, dynamic> j) => SavedFormula(
        id: j['i'] as String,
        name: j['n'] as String,
        expression: j['x'] as String,
        note: (j['o'] as String?) ?? '',
      );
}

class FormulaStore {
  static const _key = 'formulas_v1';

  static List<SavedFormula> load() {
    final raw = Prefs.instance.getString(_key);
    if (raw == null) return [];
    try {
      return (jsonDecode(raw) as List).map((e) => SavedFormula.fromJson(e as Map<String, dynamic>)).toList();
    } catch (_) {
      return [];
    }
  }

  static Future<void> save(List<SavedFormula> list) =>
      Prefs.instance.setString(_key, jsonEncode(list.map((e) => e.toJson()).toList()));

  static const examples = <(String, String, String)>[
    ('Kinetic energy', '0.5*m*v^2', 'm in kg, v in m/s → joules'),
    ('Distance (uniform acceleration)', 'u*t + 0.5*a*t^2', 's = ut + ½at²'),
    ('Final velocity', 'u + a*t', 'v = u + at'),
    ('Ohm’s law (voltage)', 'I*R', 'V = IR'),
    ('Density', 'm/V', 'ρ = m / V'),
    ('Simple pendulum period', '2*pi*sqrt(L/g)', 'L in m, g = 9.81'),
    ('Compound interest amount', 'P*(1 + r/100)^n', 'Annual compounding'),
    ('Area of a circle', 'pi*r^2', ''),
  ];
}

/// List of the user's saved formulas.
class FormulaBuilderScreen extends StatefulWidget {
  final Color categoryColor;
  const FormulaBuilderScreen({super.key, required this.categoryColor});

  @override
  State<FormulaBuilderScreen> createState() => _FormulaBuilderScreenState();
}

class _FormulaBuilderScreenState extends State<FormulaBuilderScreen> {
  late List<SavedFormula> _formulas;

  @override
  void initState() {
    super.initState();
    _formulas = FormulaStore.load();
  }

  void _addExamples() {
    final now = DateTime.now().microsecondsSinceEpoch;
    setState(() {
      for (var i = 0; i < FormulaStore.examples.length; i++) {
        final (name, expr, note) = FormulaStore.examples[i];
        if (_formulas.any((f) => f.expression == expr)) continue;
        _formulas.add(SavedFormula(id: '${now}_$i', name: name, expression: expr, note: note));
      }
    });
    FormulaStore.save(_formulas);
  }

  Future<void> _edit([SavedFormula? existing]) async {
    final result = await Navigator.push<SavedFormula>(
      context,
      MaterialPageRoute(
        builder: (_) => FormulaEditorScreen(existing: existing, color: widget.categoryColor),
      ),
    );
    if (result == null) return;
    setState(() {
      final i = _formulas.indexWhere((f) => f.id == result.id);
      if (i >= 0) {
        _formulas[i] = result;
      } else {
        _formulas.add(result);
      }
    });
    FormulaStore.save(_formulas);
  }

  Future<void> _delete(SavedFormula f) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('Delete “${f.name}”?'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancel')),
          FilledButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Delete')),
        ],
      ),
    );
    if (ok == true) {
      setState(() => _formulas.removeWhere((x) => x.id == f.id));
      FormulaStore.save(_formulas);
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = widget.categoryColor;
    final theme = Theme.of(context);
    return Scaffold(
      appBar: AppBar(title: const Text('My Formulas'), foregroundColor: c),
      floatingActionButton: FloatingActionButton.extended(
        key: const Key('new_formula'),
        onPressed: () => _edit(),
        icon: const Icon(Icons.add),
        label: const Text('Formula'),
      ),
      body: _formulas.isEmpty
          ? ListView(
              padding: const EdgeInsets.all(24),
              children: [
                const SizedBox(height: 32),
                Icon(Icons.edit_note, size: 64, color: theme.colorScheme.primary),
                const SizedBox(height: 16),
                Text('Your own calculators', textAlign: TextAlign.center, style: theme.textTheme.titleLarge),
                const SizedBox(height: 8),
                Text(
                  'Save any formula once — like 0.5*m*v^2 — and just fill in the values next time. '
                  'Variables are detected automatically.',
                  textAlign: TextAlign.center,
                  style: TextStyle(color: theme.colorScheme.onSurfaceVariant),
                ),
                const SizedBox(height: 24),
                Center(
                  child: OutlinedButton.icon(
                    key: const Key('add_examples'),
                    onPressed: _addExamples,
                    icon: const Icon(Icons.auto_awesome),
                    label: const Text('Add example formulas'),
                  ),
                ),
              ],
            )
          : ListView.separated(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 96),
              itemCount: _formulas.length,
              separatorBuilder: (_, __) => const SizedBox(height: 8),
              itemBuilder: (context, i) {
                final f = _formulas[i];
                return Card(
                  child: ListTile(
                    title: Text(f.name, style: const TextStyle(fontWeight: FontWeight.w600)),
                    subtitle: Text(f.expression, style: const TextStyle(fontFamily: 'monospace')),
                    onTap: () => Navigator.push(
                      context,
                      MaterialPageRoute(builder: (_) => FormulaSolveScreen(formula: f, color: c)),
                    ),
                    trailing: PopupMenuButton<String>(
                      onSelected: (v) => v == 'edit' ? _edit(f) : _delete(f),
                      itemBuilder: (_) => const [
                        PopupMenuItem(value: 'edit', child: Text('Edit')),
                        PopupMenuItem(value: 'delete', child: Text('Delete')),
                      ],
                    ),
                  ),
                );
              },
            ),
    );
  }
}

/// Create / edit a formula with live validation.
class FormulaEditorScreen extends StatefulWidget {
  final SavedFormula? existing;
  final Color color;
  const FormulaEditorScreen({super.key, this.existing, required this.color});

  @override
  State<FormulaEditorScreen> createState() => _FormulaEditorScreenState();
}

class _FormulaEditorScreenState extends State<FormulaEditorScreen> {
  late final _name = TextEditingController(text: widget.existing?.name ?? '');
  late final _expr = TextEditingController(text: widget.existing?.expression ?? '');
  late final _note = TextEditingController(text: widget.existing?.note ?? '');

  @override
  void dispose() {
    _name.dispose();
    _expr.dispose();
    _note.dispose();
    super.dispose();
  }

  /// Validates by evaluating with every variable set to a test value.
  String? get _error {
    final e = _expr.text.trim();
    if (e.isEmpty) return null;
    final vars = ExpressionEvaluator.variablesIn(e);
    try {
      ExpressionEvaluator(variables: {for (final v in vars) v: 1.37}).evaluate(e);
      return null;
    } on ExpressionException catch (ex) {
      // Domain errors at the test point are fine (e.g. sqrt(a-b)); syntax isn't.
      final m = ex.message;
      if (m.startsWith('Unexpected') || m.startsWith('Unknown') || m.startsWith('Missing') ||
          m.startsWith('Incomplete') || m.startsWith('Bad number')) {
        return m;
      }
      return null;
    }
  }

  @override
  Widget build(BuildContext context) {
    final vars = _expr.text.trim().isEmpty ? <String>[] : ExpressionEvaluator.variablesIn(_expr.text);
    final error = _error;
    final canSave = _name.text.trim().isNotEmpty && _expr.text.trim().isNotEmpty && error == null;
    return Scaffold(
      appBar: AppBar(
        title: Text(widget.existing == null ? 'New formula' : 'Edit formula'),
        actions: [
          TextButton(
            key: const Key('save_formula'),
            onPressed: canSave
                ? () => Navigator.pop(
                      context,
                      SavedFormula(
                        id: widget.existing?.id ?? DateTime.now().microsecondsSinceEpoch.toString(),
                        name: _name.text.trim(),
                        expression: _expr.text.trim(),
                        note: _note.text.trim(),
                      ),
                    )
                : null,
            child: const Text('Save'),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          TextField(
            key: const Key('formula_name'),
            controller: _name,
            textCapitalization: TextCapitalization.sentences,
            decoration: const InputDecoration(labelText: 'Name', hintText: 'e.g. Kinetic energy'),
            onChanged: (_) => setState(() {}),
          ),
          const SizedBox(height: 12),
          TextField(
            key: const Key('formula_expr'),
            controller: _expr,
            autocorrect: false,
            enableSuggestions: false,
            style: const TextStyle(fontFamily: 'monospace', fontSize: 18),
            decoration: InputDecoration(
              labelText: 'Formula',
              hintText: 'e.g. 0.5*m*v^2',
              errorText: error,
            ),
            onChanged: (_) => setState(() {}),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _note,
            decoration: const InputDecoration(labelText: 'Note (optional)', hintText: 'Units, reminders…'),
          ),
          const SizedBox(height: 16),
          if (vars.isNotEmpty)
            Wrap(
              spacing: 8,
              runSpacing: 4,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                const Text('Inputs:'),
                for (final v in vars) Chip(label: Text(v)),
              ],
            ),
          const SizedBox(height: 16),
          const InlineMessage(
            'Use * for multiply, / divide, ^ power. Functions: sqrt, sin, cos, tan, log, ln, abs… '
            'Constants: pi, e. Any other word becomes an input (write a*b, not ab).',
          ),
        ],
      ),
    );
  }
}

/// Fill in the variables of a saved formula and see the result.
class FormulaSolveScreen extends StatefulWidget {
  final SavedFormula formula;
  final Color color;
  const FormulaSolveScreen({super.key, required this.formula, required this.color});

  @override
  State<FormulaSolveScreen> createState() => _FormulaSolveScreenState();
}

class _FormulaSolveScreenState extends State<FormulaSolveScreen> {
  late final List<String> _vars = widget.formula.variables;
  late final Map<String, TextEditingController> _ctrls = {
    for (final v in _vars) v: TextEditingController(),
  };

  @override
  void dispose() {
    for (final c in _ctrls.values) {
      c.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final mode = SettingsScope.of(context).angleMode;
    final values = <String, double>{};
    var complete = true;
    for (final v in _vars) {
      final x = parseNum(_ctrls[v]!.text);
      if (x == null) {
        complete = false;
      } else {
        values[v] = x;
      }
    }
    String? result;
    String? error;
    if (complete) {
      try {
        result = formatNumber(
            ExpressionEvaluator(angleMode: mode, variables: values).evaluate(widget.formula.expression));
      } on ExpressionException catch (e) {
        error = e.message;
      }
    }
    return CalculatorScaffold(
      title: widget.formula.name,
      accentColor: widget.color,
      toolId: 'formula_builder',
      exportData: result == null
          ? null
          : {
              'Formula': '${widget.formula.name}: ${widget.formula.expression}',
              for (final v in _vars) v: _ctrls[v]!.text,
              'Result': result,
            },
      children: [
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                SelectableText(widget.formula.expression,
                    style: const TextStyle(fontFamily: 'monospace', fontSize: 20)),
                if (widget.formula.note.isNotEmpty) ...[
                  const SizedBox(height: 6),
                  Text(widget.formula.note, style: Theme.of(context).textTheme.bodySmall),
                ],
              ],
            ),
          ),
        ),
        const SizedBox(height: 16),
        for (final v in _vars) ...[
          NumField(
            key: Key('var_$v'),
            controller: _ctrls[v]!,
            label: v,
            signed: true,
            onChanged: (_) => setState(() {}),
          ),
          const SizedBox(height: 12),
        ],
        if (_vars.isEmpty || result != null)
          ResultPanel(
            headlineLabel: 'Result',
            headline: result ?? (() {
              try {
                return formatNumber(ExpressionEvaluator(angleMode: mode).evaluate(widget.formula.expression));
              } catch (e) {
                return 'Error';
              }
            })(),
            color: widget.color,
          )
        else if (error != null)
          InlineMessage(error, error: true)
        else
          const InlineMessage('Fill in every input to see the result.'),
      ],
    );
  }
}
