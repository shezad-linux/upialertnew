import 'package:flutter/material.dart';
import '../bloc/transactions_event.dart';

class ExportDialog extends StatefulWidget {
  final Function(ExportFormat) onExport;

  const ExportDialog({super.key, required this.onExport});

  @override
  State<ExportDialog> createState() => _ExportDialogState();
}

class _ExportDialogState extends State<ExportDialog> {
  ExportFormat _selectedFormat = ExportFormat.csv;

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Export Transactions'),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          RadioListTile<ExportFormat>(
            title: const Text('CSV'),
            value: ExportFormat.csv,
            groupValue: _selectedFormat,
            onChanged: (value) {
              setState(() {
                _selectedFormat = value!;
              });
            },
          ),
          RadioListTile<ExportFormat>(
            title: const Text('PDF'),
            value: ExportFormat.pdf,
            groupValue: _selectedFormat,
            onChanged: (value) {
              setState(() {
                _selectedFormat = value!;
              });
            },
          ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Cancel'),
        ),
        ElevatedButton(
          onPressed: () {
            widget.onExport(_selectedFormat);
            Navigator.pop(context);
          },
          child: const Text('Export'),
        ),
      ],
    );
  }
}
