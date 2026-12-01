import 'package:flutter/material.dart';
import '../../core/constants/units.dart';
import '../../core/utils/formatter.dart';
import '../../core/widgets/calculator_scaffold.dart';
import '../../widgets/number_input.dart';
import '../../widgets/unit_dropdown.dart';
import '../../widgets/result_card.dart';
import 'converter_logic.dart';
import 'converter_models.dart';

/// Universal converter screen for all conversion types
class ConverterScreen extends StatefulWidget {
  final String categoryId;

  const ConverterScreen({
    super.key,
    required this.categoryId,
  });

  @override
  State<ConverterScreen> createState() => _ConverterScreenState();
}

class _ConverterScreenState extends State<ConverterScreen> {
  final TextEditingController _inputController = TextEditingController();
  
  String? _fromUnit;
  String? _toUnit;
  ConversionResult? _result;
  ConversionCategory? _category;

  @override
  void initState() {
    super.initState();
    _category = ConverterLogic.getCategory(widget.categoryId);
    
    if (_category != null && _category!.units.isNotEmpty) {
      final unitKeys = _category!.units.keys.toList();
      _fromUnit = unitKeys.first;
      _toUnit = unitKeys.length > 1 ? unitKeys[1] : unitKeys.first;
    }

    _inputController.addListener(_performConversion);
  }

  @override
  void dispose() {
    _inputController.dispose();
    super.dispose();
  }

  void _performConversion() {
    final input = NumberFormatter.parseInput(_inputController.text);
    
    if (input == null || _fromUnit == null || _toUnit == null) {
      setState(() {
        _result = null;
      });
      return;
    }

    try {
      final result = ConverterLogic.performConversion(
        value: input,
        category: widget.categoryId,
        fromUnit: _fromUnit!,
        toUnit: _toUnit!,
      );

      setState(() {
        _result = result;
      });
    } catch (e) {
      setState(() {
        _result = null;
      });
    }
  }

  void _swapUnits() {
    if (_fromUnit == null || _toUnit == null) return;

    setState(() {
      final temp = _fromUnit;
      _fromUnit = _toUnit;
      _toUnit = temp;
    });

    _performConversion();
  }

  @override
  Widget build(BuildContext context) {
    if (_category == null) {
      return Scaffold(
        appBar: AppBar(title: const Text('Converter')),
        body: const Center(child: Text('Category not found')),
      );
    }

    final units = _category!.units;
    final unitItems = units.entries.map((e) {
      return DropdownMenuItem<String>(
        value: e.key,
        child: Text('${e.value.name} (${e.value.symbol})',
            maxLines: 1, overflow: TextOverflow.ellipsis),
      );
    }).toList();

    final input = NumberFormatter.parseInput(_inputController.text);
    final from = units[_fromUnit];
    final to = units[_toUnit];
    final exportData = (_result != null && input != null && from != null && to != null)
        ? {
            'From': '${_inputController.text} ${from.symbol}',
            'To': '${_result!.formattedValue} ${to.symbol}',
          }
        : null;

    return CalculatorScaffold(
      title: '${_category!.name} Converter',
      accentColor: Theme.of(context).colorScheme.primary,
      exportData: exportData,
      children: [
        NumberInput(
          key: const Key('converter_input'),
          controller: _inputController,
          label: 'Enter value',
          hint: '0',
        ),
        const SizedBox(height: 16),
        Row(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            Expanded(
              child: UnitDropdown(
                value: _fromUnit ?? units.keys.first,
                items: unitItems,
                onChanged: (value) {
                  setState(() => _fromUnit = value);
                  _performConversion();
                },
                label: 'From',
              ),
            ),
            IconButton(
              tooltip: 'Swap units',
              icon: const Icon(Icons.swap_horiz),
              onPressed: _swapUnits,
            ),
            Expanded(
              child: UnitDropdown(
                value: _toUnit ?? units.keys.first,
                items: unitItems,
                onChanged: (value) {
                  setState(() => _toUnit = value);
                  _performConversion();
                },
                label: 'To',
              ),
            ),
          ],
        ),
        const SizedBox(height: 16),
        if (_result != null)
          ResultCard(
            title: 'Result',
            value: '${_result!.formattedValue} ${to?.symbol ?? ''}',
          ),
        if (input != null && _fromUnit != null) ...[
          const SizedBox(height: 16),
          Text('In every unit', style: Theme.of(context).textTheme.titleSmall),
          const SizedBox(height: 4),
          Card(
            child: Column(
              children: [
                for (final e in units.entries)
                  if (e.key != _fromUnit)
                    ListTile(
                      dense: true,
                      title: Text(e.value.name),
                      trailing: Text(
                        '${_convertSafe(input, e.key)} ${e.value.symbol}',
                        style: const TextStyle(fontWeight: FontWeight.w600),
                      ),
                      onTap: () {
                        setState(() => _toUnit = e.key);
                        _performConversion();
                      },
                    ),
              ],
            ),
          ),
        ],
      ],
    );
  }

  String _convertSafe(double value, String toUnit) {
    try {
      return ConverterLogic.performConversion(
        value: value,
        category: widget.categoryId,
        fromUnit: _fromUnit!,
        toUnit: toUnit,
      ).formattedValue;
    } catch (_) {
      return '—';
    }
  }
}
