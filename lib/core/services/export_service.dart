import 'dart:io';
import 'package:csv/csv.dart';
import 'package:path_provider/path_provider.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:share_plus/share_plus.dart';
import '../../features/transactions/domain/entities/transaction.dart';
import 'package:intl/intl.dart';

class ExportService {
  Future<void> exportToCsv(List<Transaction> transactions) async {
    try {
      final List<List<dynamic>> rows = [];
      rows.add([
        "Date",
        "Time",
        "Amount",
        "Sender",
        "App",
        "Status",
        "Transaction ID"
      ]);

      for (var transaction in transactions) {
        rows.add([
          DateFormat('yyyy-MM-dd').format(transaction.timestamp),
          DateFormat('HH:mm:ss').format(transaction.timestamp),
          transaction.amount,
          transaction.senderName ?? "Unknown",
          transaction.appName,
          transaction.status.name,
          transaction.id,
        ]);
      }

      String csvData = const ListToCsvConverter().convert(rows);
      final directory = await getApplicationDocumentsDirectory();
      final path = "${directory.path}/transactions_${DateFormat('yyyyMMdd_HHmmss').format(DateTime.now())}.csv";
      final file = File(path);
      await file.writeAsString(csvData);

      await Share.shareXFiles([XFile(path)], text: 'Transaction Report (CSV)');
    } on FileSystemException catch (e) {
      throw Exception('Failed to save CSV file: ${e.message}');
    } catch (e) {
      throw Exception('CSV export failed: $e');
    }
  }

  Future<void> exportToPdf(List<Transaction> transactions) async {
    try {
      final pdf = pw.Document();

      pdf.addPage(
        pw.MultiPage(
          pageFormat: PdfPageFormat.a4,
          build: (pw.Context context) {
            return [
              pw.Header(
                level: 0,
                child: pw.Row(
                  mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                  children: [
                    pw.Text('AlertPay Transaction Report', style: pw.TextStyle(fontSize: 24, fontWeight: pw.FontWeight.bold)),
                    pw.Text(DateFormat('yyyy-MM-dd').format(DateTime.now())),
                  ],
                ),
              ),
              pw.SizedBox(height: 20),
              pw.TableHelper.fromTextArray(
                context: context,
                data: <List<String>>[
                  <String>['Date', 'Time', 'Amount', 'Sender', 'App'],
                  ...transactions.map((t) => [
                    DateFormat('yyyy-MM-dd').format(t.timestamp),
                    DateFormat('HH:mm').format(t.timestamp),
                    'Rs. ${t.amount.toStringAsFixed(2)}', // Use 'Rs.' instead of '₹' for PDF font compatibility
                    t.senderName ?? '-',
                    t.appName,
                  ]),
                ],
              ),
            ];
          },
        ),
      );

      final directory = await getApplicationDocumentsDirectory();
      final path = "${directory.path}/transactions_${DateFormat('yyyyMMdd_HHmmss').format(DateTime.now())}.pdf";
      final file = File(path);
      await file.writeAsBytes(await pdf.save());

      await Share.shareXFiles([XFile(path)], text: 'Transaction Report (PDF)');
    } on FileSystemException catch (e) {
      throw Exception('Failed to save PDF file: ${e.message}');
    } catch (e) {
      throw Exception('PDF export failed: $e');
    }
  }
}
