import 'dart:typed_data';

import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;

import '../../logic/billing/billing_service.dart';

class PdfDocumentService {
  Future<Uint8List> invoice(
      {required String hotelName,
      required InvoiceRecord invoice,
      required List<InvoiceLineInput> lines}) async {
    final document = pw.Document();
    document.addPage(pw.Page(
      pageFormat: PdfPageFormat.a4,
      build: (context) =>
          pw.Column(crossAxisAlignment: pw.CrossAxisAlignment.start, children: [
        pw.Text(hotelName,
            style: pw.TextStyle(fontSize: 22, fontWeight: pw.FontWeight.bold)),
        pw.SizedBox(height: 8),
        pw.Text('FACTURE ${invoice.number}'),
        pw.SizedBox(height: 24),
        pw.Table.fromTextArray(
            headers: const ['Désignation', 'Qté', 'Prix unitaire', 'Total'],
            data: lines
                .map((line) => [
                      line.label,
                      '${line.quantity}',
                      '${line.unitPrice} F CFA',
                      '${line.total} F CFA'
                    ])
                .toList()),
        pw.SizedBox(height: 20),
        pw.Align(
            alignment: pw.Alignment.centerRight,
            child: pw.Text('Total : ${invoice.total} F CFA',
                style: pw.TextStyle(
                    fontSize: 16, fontWeight: pw.FontWeight.bold))),
        pw.Align(
            alignment: pw.Alignment.centerRight,
            child: pw.Text('Acompte : ${invoice.deposit} F CFA')),
        pw.Align(
            alignment: pw.Alignment.centerRight,
            child: pw.Text('Solde : ${invoice.balance} F CFA')),
      ]),
    ));
    return document.save();
  }

  Future<Uint8List> reservationConfirmation(
          {required String hotelName,
          required String reservationNumber,
          required String clientName,
          required String period}) =>
      _simpleDocument('CONFIRMATION DE RÉSERVATION', hotelName, [
        'Réservation : $reservationNumber',
        'Client : $clientName',
        'Séjour : $period',
      ]);

  Future<Uint8List> policeForm(
          {required String hotelName,
          required String clientName,
          required String identityDocument,
          required String arrivalDate,
          required String departureDate}) =>
      _simpleDocument('FICHE DE POLICE', hotelName, [
        'Client : $clientName',
        'Pièce d’identité : $identityDocument',
        'Arrivée : $arrivalDate',
        'Départ : $departureDate',
      ]);

  Future<Uint8List> paymentReceipt(
          {required String hotelName,
          required String invoiceNumber,
          required int amount,
          required String paymentMethod}) =>
      _simpleDocument('REÇU DE PAIEMENT', hotelName, [
        'Facture : $invoiceNumber',
        'Montant : $amount F CFA',
        'Moyen : $paymentMethod',
      ]);

  Future<Uint8List> _simpleDocument(
      String title, String hotelName, List<String> lines) async {
    final document = pw.Document();
    document.addPage(pw.Page(
        build: (context) => pw.Column(
                crossAxisAlignment: pw.CrossAxisAlignment.start,
                children: [
                  pw.Text(hotelName,
                      style: pw.TextStyle(
                          fontSize: 22, fontWeight: pw.FontWeight.bold)),
                  pw.SizedBox(height: 24),
                  pw.Text(title,
                      style: pw.TextStyle(
                          fontSize: 18, fontWeight: pw.FontWeight.bold)),
                  pw.SizedBox(height: 20),
                  ...lines.map((line) => pw.Padding(
                      padding: const pw.EdgeInsets.only(bottom: 8),
                      child: pw.Text(line))),
                ])));
    return document.save();
  }
}
